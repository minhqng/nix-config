"""Core orchestration for desktop preference capture, validation, push, and restore."""

from __future__ import annotations

import datetime
import fcntl
import hashlib
import json
import os
import shutil
import subprocess
import tempfile
import time
import tomllib
from collections.abc import Iterator
from contextlib import contextmanager
from pathlib import Path
from typing import Any

from . import __version__
from .git_store import (
    GitSyncError,
    PushOutcome,
    ensure_worktree,
    export_revision_tree,
    get_head_commit,
    has_head_commit,
    pull_remote_if_safe,
    push_fast_forward,
    stage_and_commit_snapshot,
)
from .paths import SyncPaths, discover_repo_wallpapers_root
from .policy import (
    ALLOWED_WALLPAPER_EXTENSIONS,
    MAX_CUSTOM_PALETTE_BYTES,
    MAX_SYNCED_WALLPAPER_BYTES,
    SAFE_PALETTE_NAME_RE,
    PolicyResult,
    collect_user_palettes,
    discover_noctalia_asset_dir,
    materialize_portable_tokens,
    sanitize_luciole_settings,
    sanitize_noctalia_settings,
    scan_for_secrets_and_private_paths,
)
from .toml_codec import dumps as toml_dumps
from .toml_codec import loads as toml_loads


class SyncValidationError(RuntimeError):
    """Raised when candidate snapshot validation or secret scanning fails."""


def _utc_now_iso() -> str:
    return datetime.datetime.now(datetime.UTC).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def _read_system_revision() -> dict[str, str] | None:
    """Capture active NixOS configuration and kernel revision when running on NixOS."""
    nv = shutil.which("nixos-version")
    if not nv:
        return None
    try:
        proc = subprocess.run([nv, "--json"], capture_output=True, text=True, timeout=3, check=False)
        if proc.returncode != 0 or not proc.stdout.strip():
            return None
        parsed = json.loads(proc.stdout)
        if not isinstance(parsed, dict):
            return None
        info: dict[str, str] = {}
        for k in ("configurationRevision", "nixosVersion", "kernelVersion"):
            val = parsed.get(k)
            if isinstance(val, str) and val:
                info[k] = val
        return info or None
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        return None


def _is_empty_noctalia_overrides(data: dict[str, Any]) -> bool:
    return set(data.keys()) <= {"config_version"}


def _is_empty_snapshot(
    noctalia_sanitized: dict[str, Any],
    luciole_present: bool,
    palettes: dict[str, bytes],
    synced_wallpapers: dict[str, bytes],
) -> bool:
    return (
        _is_empty_noctalia_overrides(noctalia_sanitized)
        and not luciole_present
        and not palettes
        and not synced_wallpapers
    )


def _local_state_is_strictly_empty(paths: SyncPaths) -> bool:
    """Return True if no non-trivial user preferences or custom assets exist locally."""
    if paths.luciole_settings_toml.is_file() and not paths.luciole_settings_toml.is_symlink():
        try:
            luc = toml_loads(paths.luciole_settings_toml.read_text(encoding="utf-8"))
            if luc and luc != {"schema_version": 1}:
                return False
        except (OSError, tomllib.TOMLDecodeError):
            return False

    if paths.noctalia_palettes_dir.is_dir():
        for pal in paths.noctalia_palettes_dir.iterdir():
            if pal.suffix == ".json" and not pal.is_symlink() and pal.is_file():
                return False

    if not paths.noctalia_settings_toml.is_file():
        return True
    try:
        raw = toml_loads(paths.noctalia_settings_toml.read_text(encoding="utf-8"))
    except (OSError, tomllib.TOMLDecodeError):
        return False
    return _is_empty_noctalia_overrides(raw)


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _sha256_file_if_exists(path: Path) -> str | None:
    try:
        if path.is_file():
            return _sha256_bytes(path.read_bytes())
    except OSError:
        return None
    return None


def _compute_palettes_digest(paths: SyncPaths) -> str:
    if not paths.noctalia_palettes_dir.is_dir():
        return ""
    h = hashlib.sha256()
    for p in sorted(paths.noctalia_palettes_dir.iterdir()):
        if p.suffix == ".json" and not p.is_symlink() and p.is_file():
            h.update(p.name.encode("utf-8"))
            h.update(b"\x00")
            try:
                h.update(p.read_bytes())
            except OSError:
                continue
            h.update(b"\x00")
    return h.hexdigest()


def _watched_hashes(paths: SyncPaths) -> dict[str, str]:
    return {
        "noctalia_settings": _sha256_file_if_exists(paths.noctalia_settings_toml) or "",
        "luciole_settings": _sha256_file_if_exists(paths.luciole_settings_toml) or "",
        "palettes": _compute_palettes_digest(paths),
    }


def _atomic_write_text(target: Path, text: str, mode: int = 0o600) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_name(f".{target.name}.tmp.{os.getpid()}")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode)
    try:
        os.write(fd, text.encode("utf-8"))
    finally:
        os.close(fd)
    os.chmod(tmp, mode)
    os.replace(tmp, target)


def _atomic_write_bytes(target: Path, raw: bytes, mode: int = 0o644) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_name(f".{target.name}.tmp.{os.getpid()}")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode)
    try:
        os.write(fd, raw)
    finally:
        os.close(fd)
    os.chmod(tmp, mode)
    os.replace(tmp, target)


@contextmanager
def _state_lock(paths: SyncPaths) -> Iterator[None]:
    paths.sync_state_dir.mkdir(parents=True, exist_ok=True)
    fd = os.open(paths.lock_file, os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        try:
            fcntl.flock(fd, fcntl.LOCK_UN)
        finally:
            os.close(fd)


def _load_runtime(paths: SyncPaths) -> dict[str, Any]:
    default: dict[str, Any] = {
        "paused": False,
        "paused_since": None,
        "awaiting_initial_restore": False,
        "dirty_since": None,
        "observed_raw_sha256": {},
        "last_captured_content_hash": None,
        "last_captured_commit": None,
        "last_applied_content_hash": None,
        "last_applied_commit": None,
        "last_capture_at": None,
        "last_push_at": None,
        "last_push_attempt_at": None,
        "last_push_status": None,
        "last_push_error": None,
        "consecutive_push_failures": 0,
        "pending_push": False,
        "last_scrubbed": [],
        "last_validation_error": None,
        "notifications": {},
    }
    if not paths.runtime_json.is_file():
        return default
    try:
        loaded = json.loads(paths.runtime_json.read_text(encoding="utf-8"))
        if isinstance(loaded, dict):
            default.update(loaded)
    except (OSError, json.JSONDecodeError):
        pass
    return default


def _save_runtime(paths: SyncPaths, state: dict[str, Any]) -> None:
    _atomic_write_text(paths.runtime_json, json.dumps(state, indent=2, sort_keys=True) + "\n", mode=0o600)


def _notify_rate_limited(
    runtime: dict[str, Any],
    *,
    key: str,
    title: str,
    body: str,
    urgency: str = "normal",
    cooldown_sec: int = 600,
) -> None:
    if os.environ.get("NIX_CONFIG_STATE_NO_NOTIFY") == "1":
        return
    notify_bin = shutil.which("notify-send")
    if not notify_bin or not os.environ.get("DBUS_SESSION_BUS_ADDRESS"):
        return

    now = time.time()
    notifs = runtime.setdefault("notifications", {})
    last_ts = notifs.get(key)
    if isinstance(last_ts, (int, float)) and (now - float(last_ts)) < cooldown_sec:
        return

    try:
        subprocess.run(
            [notify_bin, "-u", urgency, "-a", "nix-config-state", title, body],
            capture_output=True,
            text=True,
            timeout=3,
            check=False,
        )
        notifs[key] = now
    except (OSError, subprocess.SubprocessError):
        pass


def _systemctl_user_timer(action: str, unit: str) -> None:
    if os.environ.get("NIX_CONFIG_STATE_SYSTEMD_TIMERS") != "1":
        return
    systemctl = shutil.which("systemctl")
    if not systemctl:
        return
    subprocess.run(
        [systemctl, "--user", action, "--no-block", unit],
        capture_output=True,
        text=True,
        timeout=3,
        check=False,
    )


def _is_wallpaper_automation_enabled(paths: SyncPaths, raw_overrides: dict[str, Any]) -> bool:
    wp_ovr = raw_overrides.get("wallpaper", {})
    if isinstance(wp_ovr, dict):
        auto_ovr = wp_ovr.get("automation", {})
        if isinstance(auto_ovr, dict) and isinstance(auto_ovr.get("enabled"), bool):
            return auto_ovr["enabled"]
    if paths.noctalia_config_toml.is_file():
        try:
            cfg = tomllib.loads(paths.noctalia_config_toml.read_text(encoding="utf-8"))
            auto_base = cfg.get("wallpaper", {}).get("automation", {})
            if isinstance(auto_base, dict) and isinstance(auto_base.get("enabled"), bool):
                return auto_base["enabled"]
        except (OSError, tomllib.TOMLDecodeError):
            pass
    return False


def _strip_ephemeral_wallpaper_rotation(data: dict[str, Any]) -> dict[str, Any]:
    copied = json.loads(json.dumps(data))
    wp = copied.get("wallpaper")
    if isinstance(wp, dict):
        wp.pop("default", None)
        wp.pop("last", None)
        wp.pop("monitors", None)
        if not wp:
            copied.pop("wallpaper", None)
    return copied


def _validate_with_app_clis(
    *,
    paths: SyncPaths,
    stage_dir: Path,
    noctalia_data: dict[str, Any],
    luciole_present: bool,
    synced_assets: dict[str, bytes],
) -> tuple[str | None, int]:
    """Validate candidate snapshot with noctalia, luciole, and gitleaks inside isolated sandbox."""
    noctalia_bin = shutil.which("noctalia")
    luciole_bin = shutil.which("luciole")
    gitleaks_bin = shutil.which("gitleaks")

    if not noctalia_bin:
        raise SyncValidationError("Required 'noctalia' validator binary not found on PATH")
    if not gitleaks_bin:
        raise SyncValidationError("Required 'gitleaks' secret scanner binary not found on PATH")

    # 1. Scan staged files destined for public Git with gitleaks.
    gl_proc = subprocess.run(
        [gitleaks_bin, "dir", "--no-banner", "--redact", "--exit-code", "1", str(stage_dir)],
        capture_output=True,
        text=True,
        timeout=15,
        check=False,
    )
    if gl_proc.returncode != 0:
        raise SyncValidationError(f"gitleaks rejected snapshot content: {(gl_proc.stdout or gl_proc.stderr).strip()}")

    with tempfile.TemporaryDirectory(prefix="ncs-validate-") as tmp:
        tmp_root = Path(tmp)
        sb_cfg = tmp_root / "cfg"
        sb_state = tmp_root / "state"
        sb_data = tmp_root / "data"
        (sb_cfg / "noctalia" / "palettes").mkdir(parents=True, exist_ok=True)
        (sb_state / "noctalia").mkdir(parents=True, exist_ok=True)
        (sb_data / "noctalia" / "synced-wallpapers").mkdir(parents=True, exist_ok=True)

        # Populate synced wallpapers into sandbox so materialized paths resolve.
        for rel, content in synced_assets.items():
            target = sb_data / "noctalia" / "synced-wallpapers" / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(content)

        # Preserve Layer A base config.toml & declarative palettes inside validation sandbox.
        if paths.noctalia_config_toml.is_file():
            shutil.copyfile(paths.noctalia_config_toml, sb_cfg / "noctalia" / "config.toml")
        if paths.noctalia_palettes_dir.is_dir():
            for pal in paths.noctalia_palettes_dir.iterdir():
                if pal.suffix == ".json" and pal.exists():
                    shutil.copyfile(pal, sb_cfg / "noctalia" / "palettes" / pal.name)
        stage_pal_dir = stage_dir / "palettes"
        if stage_pal_dir.is_dir():
            for pal in stage_pal_dir.iterdir():
                if pal.suffix == ".json":
                    shutil.copyfile(pal, sb_cfg / "noctalia" / "palettes" / pal.name)

        sb_paths = SyncPaths(
            **{
                **paths.__dict__,
                "synced_wallpapers_dir": sb_data / "noctalia" / "synced-wallpapers",
            }
        )
        missing_assets: list[str] = []
        materialized = materialize_portable_tokens(
            noctalia_data,
            paths=sb_paths,
            repo_wp_root=discover_repo_wallpapers_root(paths),
            noctalia_asset_root=discover_noctalia_asset_dir(),
            missing_assets=missing_assets,
        )
        if missing_assets:
            raise SyncValidationError(f"Unresolvable snapshot asset(s): {', '.join(missing_assets)}")

        cand_settings = sb_state / "noctalia" / "settings.toml"
        cand_settings.write_text(toml_dumps(materialized), encoding="utf-8")

        env = os.environ.copy()
        env["NOCTALIA_CONFIG_HOME"] = str(sb_cfg)
        env["NOCTALIA_STATE_HOME"] = str(sb_state)
        env["XDG_CONFIG_HOME"] = str(sb_cfg)
        env["XDG_STATE_HOME"] = str(sb_state)
        env["XDG_DATA_HOME"] = str(sb_data)

        # Validate standalone candidate settings.toml.
        v1 = subprocess.run(
            [noctalia_bin, "config", "validate", str(cand_settings)],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if v1.returncode != 0:
            raise SyncValidationError(f"noctalia config validate (settings.toml) failed:\n{(v1.stdout + v1.stderr).strip()}")

        # Validate merged Layer A + Layer B configuration.
        v2 = subprocess.run(
            [noctalia_bin, "config", "validate"],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if v2.returncode != 0:
            raise SyncValidationError(f"noctalia config validate (merged) failed:\n{(v2.stdout + v2.stderr).strip()}")

        # Obtain credential-omitted effective configuration for auditability.
        exp = subprocess.run(
            [noctalia_bin, "config", "export", "--credentials", "omit"],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if exp.returncode != 0:
            raise SyncValidationError(f"noctalia config export --credentials omit failed:\n{(exp.stdout + exp.stderr).strip()}")

        exported_sha = _sha256_bytes(exp.stdout.encode("utf-8"))

        # Validate Luciole settings if captured.
        if luciole_present:
            if not luciole_bin:
                raise SyncValidationError("Required 'luciole' validator binary not found on PATH")
            cand_luciole = stage_dir / "luciole" / "settings.toml"
            lv = subprocess.run(
                [luciole_bin, "config", "validate", str(cand_luciole)],
                env=env,
                capture_output=True,
                text=True,
                timeout=10,
                check=False,
            )
            if lv.returncode != 0:
                raise SyncValidationError(f"luciole config validate failed:\n{(lv.stdout + lv.stderr).strip()}")

        config_version = int(noctalia_data.get("config_version", 20))
        return exported_sha, config_version


def _build_snapshot_files(
    *,
    paths: SyncPaths,
    runtime: dict[str, Any],
    force: bool = False,
) -> tuple[bool, dict[str, bytes], str, list[dict[str, str]], dict[str, str]]:
    """Capture and validate live Layer B files into deterministic snapshot payload.

    Returns (should_commit, files_map, content_hash, scrub_report, observed_raw_hashes).
    """
    raw_hashes = _watched_hashes(paths)

    if not paths.noctalia_settings_toml.is_file():
        return (False, {}, "", [], raw_hashes)

    # Reject dangling/escaping symlinks on Layer B state file.
    if paths.noctalia_settings_toml.is_symlink():
        try:
            target = paths.noctalia_settings_toml.resolve()
            if str(target).startswith("/nix/store/"):
                raise SyncValidationError("~/.local/state/noctalia/settings.toml is unexpectedly a nix-store symlink")
        except OSError as exc:
            raise SyncValidationError(f"Unreadable settings.toml symlink: {exc}") from exc

    try:
        raw_noctalia_text = paths.noctalia_settings_toml.read_text(encoding="utf-8")
        raw_noctalia = toml_loads(raw_noctalia_text)
    except (OSError, tomllib.TOMLDecodeError) as exc:
        raise SyncValidationError(f"Invalid TOML in {paths.noctalia_settings_toml}: {exc}") from exc

    noctalia_res: PolicyResult = sanitize_noctalia_settings(raw_noctalia, paths)
    palettes = collect_user_palettes(paths, noctalia_res)

    luciole_res: PolicyResult | None = None
    luciole_present = paths.luciole_settings_toml.is_file() and not paths.luciole_settings_toml.is_symlink()
    if luciole_present:
        try:
            raw_luciole = toml_loads(paths.luciole_settings_toml.read_text(encoding="utf-8"))
        except (OSError, tomllib.TOMLDecodeError) as exc:
            raise SyncValidationError(f"Invalid TOML in {paths.luciole_settings_toml}: {exc}") from exc
        luciole_res = sanitize_luciole_settings(raw_luciole, paths)
        if not luciole_res.sanitized or luciole_res.sanitized == {"schema_version": 1}:
            luciole_present = False

    # Secondary fail-closed content scan across serialized dicts & palette JSONs.
    leak_findings = scan_for_secrets_and_private_paths(noctalia_res.sanitized, paths, "noctalia")
    if luciole_res and luciole_present:
        leak_findings.extend(scan_for_secrets_and_private_paths(luciole_res.sanitized, paths, "luciole"))
    for pname, pbytes in palettes.items():
        leak_findings.extend(scan_for_secrets_and_private_paths(json.loads(pbytes.decode("utf-8")), paths, f"palettes.{pname}"))
    if leak_findings:
        raise SyncValidationError("Privacy/secret check blocked capture:\n  - " + "\n  - ".join(leak_findings))

    # Collect approved non-repo wallpapers.
    synced_wallpapers: dict[str, bytes] = {}
    asset_manifest_entries: list[dict[str, str]] = []
    for asset in sorted(noctalia_res.assets.values(), key=lambda a: a.asset_id):
        if asset.kind == "synced_wallpaper" and asset.source_path is not None:
            raw_img = asset.source_path.read_bytes()
            synced_wallpapers[asset.relative_path] = raw_img
            asset_manifest_entries.append(
                {
                    "asset_id": asset.asset_id,
                    "kind": "synced",
                    "file": f"wallpapers/{asset.relative_path}",
                    "sha256": _sha256_bytes(raw_img),
                }
            )
        elif asset.kind == "repo_wallpaper" and asset.source_path is not None:
            asset_manifest_entries.append(
                {
                    "asset_id": asset.asset_id,
                    "kind": "repo",
                    "sha256": _sha256_bytes(asset.source_path.read_bytes()) if asset.source_path.is_file() else "",
                }
            )
        elif asset.kind == "noctalia_asset":
            asset_manifest_entries.append({"asset_id": asset.asset_id, "kind": "builtin"})

    scrub_entries = list(noctalia_res.scrubbed)
    if luciole_res:
        scrub_entries.extend(luciole_res.scrubbed)
    scrub_report = [{"path": s.path, "reason_code": s.reason_code, "detail": s.detail} for s in scrub_entries]

    # Never allow missing-state recovery or an uninitialized worktree to publish an empty snapshot
    # over pre-existing remote preferences before initial restoration has occurred.
    uninitialized_sync = (
        not has_head_commit(paths)
        or bool(runtime.get("awaiting_initial_restore"))
        or (not runtime.get("last_captured_content_hash") and not runtime.get("last_applied_content_hash"))
    )
    if uninitialized_sync and _is_empty_snapshot(noctalia_res.sanitized, luciole_present, palettes, synced_wallpapers):
        return (False, {}, runtime.get("last_captured_content_hash") or "", scrub_report, raw_hashes)

    # Suppress pure wallpaper-rotation churn when wallpaper automation is enabled.
    automation_enabled = _is_wallpaper_automation_enabled(paths, raw_noctalia)
    existing_snapshot_toml = paths.worktree_dir / "noctalia" / "settings.toml"
    if not force and automation_enabled and existing_snapshot_toml.is_file():
        try:
            prev_noctalia = toml_loads(existing_snapshot_toml.read_text(encoding="utf-8"))
            if _strip_ephemeral_wallpaper_rotation(prev_noctalia) == _strip_ephemeral_wallpaper_rotation(noctalia_res.sanitized):
                # Check if palettes or luciole changed.
                prev_luciole = paths.worktree_dir / "luciole" / "settings.toml"
                luciole_same = (
                    not luciole_present and not prev_luciole.exists()
                ) or (
                    luciole_present
                    and prev_luciole.is_file()
                    and toml_loads(prev_luciole.read_text(encoding="utf-8")) == luciole_res.sanitized  # type: ignore[union-attr]
                )
                prev_palettes = (
                    {p.name: p.read_bytes() for p in sorted((paths.worktree_dir / "palettes").glob("*.json"))}
                    if (paths.worktree_dir / "palettes").is_dir()
                    else {}
                )
                if luciole_same and prev_palettes == palettes:
                    scrub_list = [
                        {"path": s.path, "reason_code": s.reason_code, "detail": s.detail}
                        for s in noctalia_res.scrubbed
                    ]
                    return (False, {}, runtime.get("last_captured_content_hash") or "", scrub_list, raw_hashes)
        except (OSError, tomllib.TOMLDecodeError):
            pass

    noctalia_toml_str = toml_dumps(
        noctalia_res.sanitized,
        header_comment="Sanitized Noctalia Layer B preference overrides synchronized by nix-config-state.",
    )
    luciole_toml_str = (
        toml_dumps(
            luciole_res.sanitized,  # type: ignore[union-attr]
            header_comment="Sanitized Luciole UI preference overrides synchronized by nix-config-state.",
        )
        if luciole_present
        else ""
    )

    files: dict[str, bytes] = {
        "noctalia/settings.toml": noctalia_toml_str.encode("utf-8"),
    }
    if luciole_present:
        files["luciole/settings.toml"] = luciole_toml_str.encode("utf-8")
    for pname, pbytes in palettes.items():
        files[f"palettes/{pname}"] = pbytes
    for wrel, wbytes in synced_wallpapers.items():
        files[f"wallpapers/{wrel}"] = wbytes

    content_hash_input = json.dumps(
        {rel: _sha256_bytes(blob) for rel, blob in sorted(files.items())},
        sort_keys=True,
    ).encode("utf-8")
    content_hash = _sha256_bytes(content_hash_input)

    readme_text = (
        f"# Desktop State Snapshot (`{paths.host}`)\n\n"
        "Automated privacy-sanitized GUI preference overrides for NixOS NUN desktop (`state/` branch).\n\n"
        "- **Layer B Source**: `~/.local/state/noctalia/settings.toml` (+ optional `~/.config/luciole/settings.toml`)\n"
        "- **Layer A Policy**: Security, lock/idle timers, polkit, hooks, plugins, credentials, and personal media stay local-only.\n"
        f"- **Host / Profile**: `{paths.host}` / `{paths.profile}`\n"
        f"- **Tools**: `nix-config-state {__version__}`\n"
    )
    files["README.md"] = readme_text.encode("utf-8")

    with tempfile.TemporaryDirectory(prefix="ncs-stage-") as stage_tmp:
        stage_dir = Path(stage_tmp)
        for rel, blob in files.items():
            out_path = stage_dir / rel
            out_path.parent.mkdir(parents=True, exist_ok=True)
            out_path.write_bytes(blob)

        exported_sha, config_version = _validate_with_app_clis(
            paths=paths,
            stage_dir=stage_dir,
            noctalia_data=noctalia_res.sanitized,
            luciole_present=luciole_present,
            synced_assets=synced_wallpapers,
        )

    manifest = {
        "snapshot_schema_version": 1,
        "host": paths.host,
        "profile": paths.profile,
        "captured_at": _utc_now_iso(),
        "content_hash": content_hash,
        "system_revision": _read_system_revision(),
        "apps": {
            "noctalia": {
                "config_version": config_version,
                "sanitized_sha256": _sha256_bytes(files["noctalia/settings.toml"]),
                "exported_redacted_sha256": exported_sha,
                "validation_passed": True,
            },
            "luciole": {
                "present": luciole_present,
                "schema_version": 1 if luciole_present else None,
                "sanitized_sha256": _sha256_bytes(files["luciole/settings.toml"]) if luciole_present else None,
                "validation_passed": True if luciole_present else None,
            },
        },
        "assets": {
            "palettes": [
                {"name": Path(k).stem, "file": f"palettes/{k}", "sha256": _sha256_bytes(v)}
                for k, v in sorted(palettes.items())
            ],
            "wallpapers": asset_manifest_entries,
        },
        "scrubbed_count": len(scrub_report),
    }
    files["manifest.json"] = (json.dumps(manifest, indent=2, sort_keys=True) + "\n").encode("utf-8")

    # Rescan manifest.json itself through gitleaks cleanly before commit.
    gitleaks_bin = shutil.which("gitleaks")
    if gitleaks_bin:
        with tempfile.TemporaryDirectory(prefix="ncs-manifest-scan-") as mt:
            mf = Path(mt) / "manifest.json"
            mf.write_bytes(files["manifest.json"])
            gl_m = subprocess.run(
                [gitleaks_bin, "dir", "--no-banner", "--redact", "--exit-code", "1", mt],
                capture_output=True,
                text=True,
                timeout=10,
                check=False,
            )
            if gl_m.returncode != 0:
                raise SyncValidationError("gitleaks rejected generated manifest.json")

    return (True, files, content_hash, scrub_report, raw_hashes)


def _emit_scrub_notifications(runtime: dict[str, Any], scrub_report: list[dict[str, str]]) -> None:
    if not scrub_report:
        return
    private_wps = [s for s in scrub_report if s["reason_code"] == "DENY_LOCAL_PRIVATE_ASSET"]
    exec_hooks = [s for s in scrub_report if s["reason_code"] in {"DENY_EXECUTABLE_HOOK", "DENY_EXECUTABLE_OR_SECRET"}]
    if private_wps:
        key = "scrub-private-wp:" + hashlib.sha256(",".join(s["path"] for s in private_wps).encode()).hexdigest()[:12]
        _notify_rate_limited(
            runtime,
            key=key,
            title="Desktop sync: personal wallpaper kept local",
            body=(
                "An unapproved or personal wallpaper path was kept local and excluded from public Git sync "
                f"({len(private_wps)} field(s)). Move shared wallpapers into ~/.local/share/noctalia/synced-wallpapers/."
            ),
            urgency="low",
            cooldown_sec=3600,
        )
    if exec_hooks:
        key = "scrub-exec:" + hashlib.sha256(",".join(s["path"] for s in exec_hooks).encode()).hexdigest()[:12]
        _notify_rate_limited(
            runtime,
            key=key,
            title="Desktop sync: command/hook excluded",
            body=(
                f"Excluded {len(exec_hooks)} executable/hook setting(s) from public Git sync "
                "while keeping them intact locally."
            ),
            urgency="normal",
            cooldown_sec=3600,
        )


def mark_dirty(paths: SyncPaths) -> dict[str, Any]:
    """Handle path-watch notifications cleanly by scheduling a 25s quiet-time debounce timer."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        if runtime.get("paused"):
            return {"action": "skipped_paused"}
        current_hashes = _watched_hashes(paths)
        if current_hashes == runtime.get("observed_raw_sha256"):
            return {"action": "unchanged"}
        runtime["dirty_since"] = time.time()
        _save_runtime(paths, runtime)
        _systemctl_user_timer("restart", "noctalia-state-debounce.timer")
        return {"action": "debounce_scheduled", "dirty_since": runtime["dirty_since"]}


def capture_once(paths: SyncPaths, *, force: bool = False) -> dict[str, Any]:
    """Capture, validate, sanitize, and locally commit desktop preferences."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        if runtime.get("paused") and not force:
            return {"status": "paused", "committed": False}

        try:
            should_commit, files, content_hash, scrub_report, raw_hashes = _build_snapshot_files(
                paths=paths,
                runtime=runtime,
                force=force,
            )
        except (SyncValidationError, ValueError) as exc:
            err_msg = str(exc)
            runtime["last_validation_error"] = err_msg
            _notify_rate_limited(
                runtime,
                key="validation-error:" + _sha256_bytes(err_msg.encode())[:12],
                title="Desktop state sync validation failed",
                body=err_msg[:300],
                urgency="critical",
                cooldown_sec=300,
            )
            _save_runtime(paths, runtime)
            return {"status": "validation_error", "error": err_msg, "committed": False}

        runtime["last_validation_error"] = None
        runtime["last_scrubbed"] = scrub_report
        _emit_scrub_notifications(runtime, scrub_report)

        if not should_commit:
            runtime["observed_raw_sha256"] = raw_hashes
            runtime["dirty_since"] = None
            _save_runtime(paths, runtime)
            return {"status": "no_changes", "committed": False, "scrubbed": len(scrub_report)}

        summary_msg = f"state({paths.host}): capture validated desktop preferences"
        try:
            # If local worktree is unborn (e.g., offline initial boot) and network is now available,
            # pull existing remote history before committing so history stays fast-forward.
            if not has_head_commit(paths):
                pull_remote_if_safe(paths, timeout_sec=3)
            created, commit_sha = stage_and_commit_snapshot(
                paths,
                files,
                content_hash=content_hash,
                commit_message=summary_msg,
            )
        except GitSyncError as exc:
            err_msg = str(exc)
            runtime["last_validation_error"] = err_msg
            _save_runtime(paths, runtime)
            return {"status": "git_error", "error": err_msg, "committed": False}

        runtime["observed_raw_sha256"] = raw_hashes
        runtime["dirty_since"] = None
        runtime["awaiting_initial_restore"] = False
        runtime["last_captured_content_hash"] = content_hash
        runtime["last_captured_commit"] = commit_sha
        runtime["last_capture_at"] = _utc_now_iso()
        if created:
            runtime["pending_push"] = True
            _systemctl_user_timer("restart", "noctalia-state-push.timer")
        _save_runtime(paths, runtime)
        return {
            "status": "committed" if created else "unchanged",
            "committed": created,
            "commit": commit_sha,
            "content_hash": content_hash,
            "scrubbed": len(scrub_report),
        }


def push_pending(paths: SyncPaths, *, force: bool = False, timeout_sec: int = 8) -> dict[str, Any]:
    """Push pending local commits to remote fast-forward safely."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        if runtime.get("paused") and not force:
            return {"status": "paused", "pushed": False}

        outcome: PushOutcome = push_fast_forward(paths, timeout_sec=timeout_sec)
        runtime["last_push_attempt_at"] = _utc_now_iso()
        runtime["last_push_status"] = outcome.status

        if outcome.status in {"pushed", "up_to_date"}:
            if outcome.status == "pushed":
                runtime["last_push_at"] = _utc_now_iso()
            runtime["pending_push"] = False
            runtime["consecutive_push_failures"] = 0
            runtime["last_push_error"] = None
        elif outcome.status == "uninitialized":
            runtime["pending_push"] = False
            runtime["last_push_error"] = outcome.message
        elif outcome.status == "diverged":
            runtime["pending_push"] = True
            runtime["consecutive_push_failures"] = int(runtime.get("consecutive_push_failures", 0)) + 1
            runtime["last_push_error"] = outcome.message
            _notify_rate_limited(
                runtime,
                key="git-diverged",
                title="Desktop state branch diverged on GitHub",
                body=outcome.message + " Run `nix-config-state status` to inspect.",
                urgency="critical",
                cooldown_sec=1800,
            )
        else:
            runtime["pending_push"] = True
            failures = int(runtime.get("consecutive_push_failures", 0)) + 1
            runtime["consecutive_push_failures"] = failures
            runtime["last_push_error"] = outcome.message
            if outcome.status == "auth_failed" or failures >= 3:
                _notify_rate_limited(
                    runtime,
                    key=f"push-fail-{outcome.status}",
                    title="Desktop state GitHub push deferred",
                    body=f"{outcome.status}: {outcome.message[:220]}",
                    urgency="normal",
                    cooldown_sec=1800,
                )

        _save_runtime(paths, runtime)
        return {
            "status": outcome.status,
            "pushed": outcome.status == "pushed",
            "message": outcome.message,
            "head": outcome.head_commit,
            "remote": outcome.remote_commit,
        }


def sync_now(paths: SyncPaths, *, force: bool = True) -> dict[str, Any]:
    """Immediately capture, validate, commit, and attempt remote push."""
    cap = capture_once(paths, force=force)
    if cap["status"] in {"validation_error", "git_error"}:
        return {"capture": cap, "push": None, "ok": False}
    psh = push_pending(paths, force=force, timeout_sec=10)
    ok = cap["status"] in {"committed", "unchanged", "no_changes"} and psh["status"] in {"pushed", "up_to_date", "offline", "uninitialized"}
    return {"capture": cap, "push": psh, "ok": ok}


def reconcile_periodic(paths: SyncPaths) -> dict[str, Any]:
    """Catch missed filesystem changes and push queued commits."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        if runtime.get("paused"):
            return {"status": "paused"}
        current_hashes = _watched_hashes(paths)
        raw_changed = current_hashes != runtime.get("observed_raw_sha256")
        pending = bool(runtime.get("pending_push"))
        dirty_since = runtime.get("dirty_since")

    cap_res: dict[str, Any] | None = None
    # Wait until quiet period (20s) has elapsed if a recent edit was marked dirty.
    if raw_changed:
        if isinstance(dirty_since, (int, float)) and (time.time() - float(dirty_since)) < 20:
            return {"status": "waiting_for_debounce"}
        cap_res = capture_once(paths, force=False)
        with _state_lock(paths):
            pending = bool(_load_runtime(paths).get("pending_push"))

    push_res: dict[str, Any] | None = None
    if pending:
        push_res = push_pending(paths, force=False, timeout_sec=8)
    return {"status": "ok", "capture": cap_res, "push": push_res}


def flush_on_logout(paths: SyncPaths) -> dict[str, Any]:
    """Best-effort rapid capture & push before session exit without stalling logout."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        if runtime.get("paused"):
            return {"status": "paused"}
    t0 = time.monotonic()
    cap = capture_once(paths, force=False)
    psh = None
    with _state_lock(paths):
        pending = bool(_load_runtime(paths).get("pending_push"))
    if pending and (time.monotonic() - t0) < 2.2:
        psh = push_pending(paths, force=False, timeout_sec=1)
    return {"status": "flushed", "capture": cap, "push": psh}


def _apply_snapshot_locked(
    paths: SyncPaths,
    runtime: dict[str, Any],
    *,
    force: bool,
    snapshot_dir: Path | None = None,
    commit_sha: str | None = None,
) -> dict[str, Any]:
    src_root = snapshot_dir or paths.worktree_dir
    manifest_file = src_root / "manifest.json"
    snap_noctalia = src_root / "noctalia" / "settings.toml"
    if manifest_file.is_symlink() or snap_noctalia.is_symlink():
        raise SyncValidationError("Refusing restore: snapshot contains symlinked metadata/config")
    if not manifest_file.is_file() or not snap_noctalia.is_file():
        return {"status": "no_snapshot", "restored": False}

    try:
        manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
        snap_data = toml_loads(snap_noctalia.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError, tomllib.TOMLDecodeError) as exc:
        raise SyncValidationError(f"Corrupt snapshot in {src_root}: {exc}") from exc

    # Re-run strict policy on the snapshot being restored (defense against hand-edited remote repo).
    policy_check = sanitize_noctalia_settings(snap_data, paths)
    if policy_check.scrubbed:
        scrub_paths = ", ".join(s.path for s in policy_check.scrubbed)
        raise SyncValidationError(f"Refusing restore: snapshot contains disallowed keys ({scrub_paths})")
    snap_leaks = scan_for_secrets_and_private_paths(policy_check.sanitized, paths, "restore")
    if snap_leaks:
        raise SyncValidationError("Refusing restore: security scan flagged snapshot: " + "; ".join(snap_leaks))

    # Stage & verify approved synced wallpapers + custom palettes cleanly BEFORE touching live state.
    staged_wallpapers: dict[str, bytes] = {}
    for wp_entry in manifest.get("assets", {}).get("wallpapers", []):
        if wp_entry.get("kind") == "synced":
            rel_file = wp_entry.get("file", "")
            if not rel_file.startswith("wallpapers/"):
                raise SyncValidationError(f"Invalid snapshot wallpaper entry: {rel_file}")
            rel_name = rel_file[len("wallpapers/") :]
            if not rel_name or ".." in Path(rel_name).parts:
                raise SyncValidationError(f"Unsafe snapshot wallpaper path: {rel_name}")
            if Path(rel_name).suffix.lower() not in ALLOWED_WALLPAPER_EXTENSIONS:
                raise SyncValidationError(f"Unsupported snapshot wallpaper extension: {rel_name}")
            src = src_root / rel_file
            if src.is_symlink() or not src.is_file():
                raise SyncValidationError(f"Missing or unsafe wallpaper asset in snapshot: {rel_file}")
            blob = src.read_bytes()
            if len(blob) > MAX_SYNCED_WALLPAPER_BYTES:
                raise SyncValidationError(f"Oversized snapshot wallpaper asset: {rel_file}")
            expected_sha = wp_entry.get("sha256")
            if expected_sha and _sha256_bytes(blob) != expected_sha:
                raise SyncValidationError(f"Wallpaper SHA-256 mismatch for {rel_file}")
            staged_wallpapers[rel_name] = blob

    staged_palettes: dict[str, bytes] = {}
    snap_pal_dir = src_root / "palettes"
    if snap_pal_dir.is_dir():
        for pal in sorted(snap_pal_dir.glob("*.json")):
            if pal.is_symlink() or not pal.is_file():
                raise SyncValidationError(f"Unsafe palette entry in snapshot: {pal.name}")
            if not SAFE_PALETTE_NAME_RE.match(pal.stem):
                raise SyncValidationError(f"Unsafe palette filename in snapshot: {pal.name}")
            pbytes = pal.read_bytes()
            if len(pbytes) > MAX_CUSTOM_PALETTE_BYTES:
                raise SyncValidationError(f"Oversized palette in snapshot: {pal.name}")
            try:
                parsed_pal = json.loads(pbytes.decode("utf-8"))
            except (UnicodeDecodeError, json.JSONDecodeError) as exc:
                raise SyncValidationError(f"Invalid JSON in snapshot palette {pal.name}: {exc}") from exc
            if not isinstance(parsed_pal, dict):
                raise SyncValidationError(f"Snapshot palette root must be a JSON object: {pal.name}")
            staged_palettes[pal.name] = pbytes

    snap_luciole = src_root / "luciole" / "settings.toml"
    luciole_data: dict[str, Any] | None = None
    if snap_luciole.is_symlink():
        raise SyncValidationError("Refusing restore: snapshot Luciole settings cannot be a symlink")
    if snap_luciole.is_file():
        raw_luc = toml_loads(snap_luciole.read_text(encoding="utf-8"))
        luc_check = sanitize_luciole_settings(raw_luc, paths)
        if luc_check.scrubbed:
            raise SyncValidationError("Refusing restore: snapshot Luciole settings contain disallowed keys")
        luciole_data = luc_check.sanitized

    # Validate compatibility & merged config inside isolated temp dir FIRST before writing real HOME.
    noctalia_bin = shutil.which("noctalia")
    if not noctalia_bin:
        raise SyncValidationError("Cannot validate restore: 'noctalia' binary missing on PATH")

    with tempfile.TemporaryDirectory(prefix="ncs-restore-check-") as chk:
        chk_root = Path(chk)
        sb_cfg = chk_root / "cfg"
        sb_state = chk_root / "state"
        sb_data = chk_root / "data"
        (sb_cfg / "noctalia" / "palettes").mkdir(parents=True, exist_ok=True)
        (sb_state / "noctalia").mkdir(parents=True, exist_ok=True)
        (sb_data / "noctalia" / "synced-wallpapers").mkdir(parents=True, exist_ok=True)

        for rel, blob in staged_wallpapers.items():
            t = sb_data / "noctalia" / "synced-wallpapers" / rel
            t.parent.mkdir(parents=True, exist_ok=True)
            t.write_bytes(blob)

        if paths.noctalia_config_toml.is_file():
            shutil.copyfile(paths.noctalia_config_toml, sb_cfg / "noctalia" / "config.toml")
        if paths.noctalia_palettes_dir.is_dir():
            for pal in paths.noctalia_palettes_dir.iterdir():
                if pal.suffix == ".json" and pal.exists():
                    shutil.copyfile(pal, sb_cfg / "noctalia" / "palettes" / pal.name)
        for pname, pbytes in staged_palettes.items():
            pal_dst = sb_cfg / "noctalia" / "palettes" / pname
            if not pal_dst.exists():
                pal_dst.write_bytes(pbytes)

        sb_paths = SyncPaths(**{**paths.__dict__, "synced_wallpapers_dir": sb_data / "noctalia" / "synced-wallpapers"})
        missing_assets: list[str] = []
        mat_check = materialize_portable_tokens(
            policy_check.sanitized,
            paths=sb_paths,
            repo_wp_root=discover_repo_wallpapers_root(paths),
            noctalia_asset_root=discover_noctalia_asset_dir(),
            missing_assets=missing_assets,
        )
        # Degrade gracefully on missing external repo wallpaper only if non-fatal, wait — actually
        # materialize cleanly stripping unresolved single wallpaper path or verifying schema!
        if missing_assets and not mat_check.get("config_version"):
            raise SyncValidationError(f"Unresolvable assets: {missing_assets}")

        cand_toml_path = sb_state / "noctalia" / "settings.toml"
        cand_toml_path.write_text(toml_dumps(mat_check), encoding="utf-8")

        env = os.environ.copy()
        env["NOCTALIA_CONFIG_HOME"] = str(sb_cfg)
        env["NOCTALIA_STATE_HOME"] = str(sb_state)
        env["XDG_CONFIG_HOME"] = str(sb_cfg)
        env["XDG_STATE_HOME"] = str(sb_state)
        v_proc = subprocess.run(
            [noctalia_bin, "config", "validate", str(cand_toml_path)],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if v_proc.returncode != 0:
            raise SyncValidationError(
                f"Snapshot schema incompatible with installed Noctalia:\n{(v_proc.stdout + v_proc.stderr).strip()}"
            )

        v_merged = subprocess.run(
            [noctalia_bin, "config", "validate"],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if v_merged.returncode != 0:
            raise SyncValidationError(
                f"Snapshot incompatible with installed Noctalia (version/merge check):\n"
                f"{(v_merged.stdout + v_merged.stderr).strip()}"
            )

        if luciole_data is not None:
            luciole_bin = shutil.which("luciole")
            if luciole_bin:
                lpath = chk_root / "luciole-settings.toml"
                lpath.write_text(toml_dumps(luciole_data), encoding="utf-8")
                lv = subprocess.run([luciole_bin, "config", "validate", str(lpath)], capture_output=True, text=True, timeout=10, check=False)
                if lv.returncode != 0:
                    raise SyncValidationError(f"Luciole snapshot incompatible:\n{(lv.stdout + lv.stderr).strip()}")

    # Backup existing state cleanly before replacing if force-restoring.
    if force and (paths.noctalia_settings_toml.exists() or paths.luciole_settings_toml.exists()):
        ts = datetime.datetime.now(datetime.UTC).strftime("%Y%m%dT%H%M%SZ")
        paths.backups_dir.mkdir(parents=True, exist_ok=True)
        bdir = paths.backups_dir / f"pre-restore-{ts}"
        suffix = 1
        while bdir.exists():
            bdir = paths.backups_dir / f"pre-restore-{ts}-{suffix}"
            suffix += 1
        bdir.mkdir(parents=True, exist_ok=False)
        if paths.noctalia_settings_toml.is_file():
            shutil.copyfile(paths.noctalia_settings_toml, bdir / "noctalia-settings.toml")
        if paths.luciole_settings_toml.is_file():
            shutil.copyfile(paths.luciole_settings_toml, bdir / "luciole-settings.toml")

    # Apply real target assets and TOML atomically.
    for rel, blob in staged_wallpapers.items():
        _atomic_write_bytes(paths.synced_wallpapers_dir / rel, blob, mode=0o644)

    paths.noctalia_palettes_dir.mkdir(parents=True, exist_ok=True)
    for pname, pbytes in staged_palettes.items():
        dst = paths.noctalia_palettes_dir / pname
        # Never clobber declarative Nix store symlinks (Layer A owns them).
        if dst.is_symlink():
            continue
        _atomic_write_bytes(dst, pbytes, mode=0o644)

    missing_real: list[str] = []
    materialized_real = materialize_portable_tokens(
        policy_check.sanitized,
        paths=paths,
        repo_wp_root=discover_repo_wallpapers_root(paths),
        noctalia_asset_root=discover_noctalia_asset_dir(),
        missing_assets=missing_real,
    )
    _atomic_write_text(paths.noctalia_settings_toml, toml_dumps(materialized_real), mode=0o600)

    if luciole_data is not None:
        _atomic_write_text(paths.luciole_settings_toml, toml_dumps(luciole_data), mode=0o644)
    elif force and paths.luciole_settings_toml.is_file() and not paths.luciole_settings_toml.is_symlink():
        paths.luciole_settings_toml.unlink()

    # Update observed_raw_sha256 immediately so watcher does not treat restored files as new GUI edits.
    applied_commit = commit_sha or get_head_commit(paths)
    content_hash = str(manifest.get("content_hash") or "")
    runtime["observed_raw_sha256"] = _watched_hashes(paths)
    runtime["awaiting_initial_restore"] = False
    runtime["last_applied_content_hash"] = content_hash
    runtime["last_applied_commit"] = applied_commit
    runtime["last_captured_content_hash"] = content_hash
    runtime["dirty_since"] = None
    runtime["last_validation_error"] = None
    _save_runtime(paths, runtime)

    return {
        "status": "restored",
        "restored": True,
        "commit": applied_commit,
        "content_hash": content_hash,
        "missing_assets": missing_real,
    }


def reconcile_login(paths: SyncPaths) -> dict[str, Any]:
    """Session-start reconciliation before noctalia.service starts.

    - Preserves newer/existing local settings.toml cleanly without blocking login on network.
    - Restores missing Layer B state cleanly on fresh install / cleared state dir.
    """
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        live_present = paths.noctalia_settings_toml.is_file()
        retry_pending_restore = bool(runtime.get("awaiting_initial_restore")) and _local_state_is_strictly_empty(paths)
        should_restore = (not live_present) or retry_pending_restore

        try:
            ensure_worktree(paths, fetch_remote=should_restore, network_timeout=5)
        except (GitSyncError, OSError, subprocess.SubprocessError) as exc:
            if should_restore:
                runtime["awaiting_initial_restore"] = True
                _save_runtime(paths, runtime)
            return {"status": "git_error", "error": str(exc), "restored": False}

        if should_restore:
            try:
                pull_outcome = pull_remote_if_safe(paths, timeout_sec=5)
            except (GitSyncError, OSError, subprocess.SubprocessError) as exc:
                pull_outcome = PushOutcome(status="offline", message=str(exc))

            try:
                res = _apply_snapshot_locked(paths, runtime, force=False)
                if not res["restored"]:
                    runtime["awaiting_initial_restore"] = True
                    _save_runtime(paths, runtime)
                return {"status": res["status"], "restored": res["restored"], "pull": pull_outcome.status}
            except (SyncValidationError, ValueError) as exc:
                err = str(exc)
                runtime["awaiting_initial_restore"] = True
                runtime["last_validation_error"] = err
                _save_runtime(paths, runtime)
                _notify_rate_limited(
                    runtime,
                    key="restore-failed:" + _sha256_bytes(err.encode())[:12],
                    title="Desktop state auto-restore skipped",
                    body=err[:260],
                    urgency="critical",
                    cooldown_sec=300,
                )
                return {"status": "restore_error", "error": err, "restored": False}

        # Live local settings exist -> local state stays authoritative (never delay login on GitHub).
        if runtime.get("awaiting_initial_restore"):
            runtime["awaiting_initial_restore"] = False
            _save_runtime(paths, runtime)
        current_hashes = _watched_hashes(paths)
        changed_while_away = current_hashes != runtime.get("observed_raw_sha256")
        if changed_while_away and not runtime.get("paused"):
            runtime["dirty_since"] = time.time()
            _save_runtime(paths, runtime)
            _systemctl_user_timer("restart", "noctalia-state-debounce.timer")
        elif runtime.get("pending_push") and not runtime.get("paused"):
            _systemctl_user_timer("restart", "noctalia-state-push.timer")

        return {
            "status": "local_authoritative",
            "restored": False,
            "changed_while_away": changed_while_away,
            "pull": "skipped_local_authoritative",
        }


def restore(
    paths: SyncPaths,
    *,
    fetch: bool = False,
    force: bool = False,
    rev: str | None = None,
) -> dict[str, Any]:
    """Explicit restore command (fresh setup with --fetch or intentional recovery with --force/--rev)."""
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        live_present = paths.noctalia_settings_toml.is_file()
        if live_present and not force:
            return {
                "status": "local_exists",
                "restored": False,
                "message": (
                    f"{paths.noctalia_settings_toml} already exists locally. "
                    "Pass --force to back up local state and replace it with the synchronized snapshot."
                ),
            }

        try:
            ensure_worktree(paths, fetch_remote=fetch, network_timeout=10)
        except GitSyncError as exc:
            return {"status": "git_error", "restored": False, "error": str(exc)}

        pull_res = pull_remote_if_safe(paths, timeout_sec=10) if fetch else None
        if fetch and pull_res and pull_res.status == "diverged" and not force and not rev:
            return {
                "status": "diverged",
                "restored": False,
                "message": pull_res.message,
            }

        try:
            if rev:
                with tempfile.TemporaryDirectory(prefix="ncs-rev-") as rev_tmp:
                    rev_dir = Path(rev_tmp)
                    resolved_sha = export_revision_tree(paths, rev, rev_dir)
                    res = _apply_snapshot_locked(
                        paths,
                        runtime,
                        force=force,
                        snapshot_dir=rev_dir,
                        commit_sha=resolved_sha,
                    )
            else:
                res = _apply_snapshot_locked(paths, runtime, force=force)
            return {**res, "pull": pull_res.status if pull_res else None}
        except (SyncValidationError, GitSyncError, ValueError) as exc:
            err = str(exc)
            runtime["last_validation_error"] = err
            _save_runtime(paths, runtime)
            return {"status": "validation_error", "restored": False, "error": err}


def set_paused(paths: SyncPaths, paused: bool) -> dict[str, Any]:
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        runtime["paused"] = paused
        runtime["paused_since"] = _utc_now_iso() if paused else None
        _save_runtime(paths, runtime)
        return {"paused": paused, "paused_since": runtime["paused_since"]}


def get_status(paths: SyncPaths) -> dict[str, Any]:
    with _state_lock(paths):
        runtime = _load_runtime(paths)
        current_hashes = _watched_hashes(paths)
        dirty = current_hashes != runtime.get("observed_raw_sha256")
        head_commit = get_head_commit(paths)

        manifest_summary: dict[str, Any] | None = None
        mf = paths.worktree_dir / "manifest.json"
        if mf.is_file():
            try:
                manifest_summary = json.loads(mf.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                manifest_summary = None

        return {
            "host": paths.host,
            "profile": paths.profile,
            "branch": paths.branch,
            "remote": paths.remote,
            "remote_url": paths.remote_url,
            "read_remote_url": paths.read_remote_url,
            "worktree_dir": str(paths.worktree_dir),
            "worktree_present": (paths.worktree_dir / ".git").exists(),
            "head_commit": head_commit,
            "last_captured_commit": runtime.get("last_captured_commit"),
            "last_applied_commit": runtime.get("last_applied_commit"),
            "awaiting_initial_restore": bool(runtime.get("awaiting_initial_restore")),
            "noctalia_settings_toml": str(paths.noctalia_settings_toml),
            "noctalia_settings_exists": paths.noctalia_settings_toml.is_file(),
            "luciole_settings_toml": str(paths.luciole_settings_toml),
            "luciole_settings_exists": paths.luciole_settings_toml.is_file(),
            "paused": bool(runtime.get("paused")),
            "paused_since": runtime.get("paused_since"),
            "dirty_uncaptured": dirty,
            "pending_push": bool(runtime.get("pending_push")),
            "consecutive_push_failures": runtime.get("consecutive_push_failures", 0),
            "last_capture_at": runtime.get("last_capture_at"),
            "last_push_at": runtime.get("last_push_at"),
            "last_push_attempt_at": runtime.get("last_push_attempt_at"),
            "last_push_status": runtime.get("last_push_status"),
            "last_push_error": runtime.get("last_push_error"),
            "last_validation_error": runtime.get("last_validation_error"),
            "last_scrubbed": runtime.get("last_scrubbed", []),
            "manifest": manifest_summary,
        }
