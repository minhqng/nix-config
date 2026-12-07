"""Path resolution and runtime asset location for Noctalia/Luciole sync."""

from __future__ import annotations

import os
import re
import tomllib
from dataclasses import dataclass
from pathlib import Path

REPO_WALLPAPER_TOKEN = "@REPO_WALLPAPERS@"
SYNCED_WALLPAPER_TOKEN = "@SYNCED_WALLPAPER@"
NOCTALIA_ASSET_TOKEN = "@NOCTALIA_ASSET@"

_GITHUB_SSH_RE = re.compile(r"^(?:ssh://)?git@github\.com[:/](?P<repo>[^/\s]+/[^/\s]+?)(?:\.git)?/?$")


def derive_public_read_url(remote_url: str) -> str:
    """Map an authenticated GitHub SSH URL to its anonymous HTTPS read URL."""
    m = _GITHUB_SSH_RE.match(remote_url.strip())
    if m:
        return f"https://github.com/{m.group('repo')}.git"
    return remote_url.strip()


def _env_path(name: str, default: Path) -> Path:
    raw = os.environ.get(name, "").strip()
    if raw:
        return Path(raw).expanduser()
    return default


@dataclass(frozen=True)
class SyncPaths:
    home: Path
    xdg_config_home: Path
    xdg_state_home: Path
    xdg_data_home: Path
    noctalia_config_dir: Path
    noctalia_state_dir: Path
    noctalia_config_toml: Path
    noctalia_settings_toml: Path
    noctalia_palettes_dir: Path
    luciole_config_dir: Path
    luciole_config_toml: Path
    luciole_settings_toml: Path
    sync_state_dir: Path
    runtime_json: Path
    lock_file: Path
    backups_dir: Path
    synced_wallpapers_dir: Path
    host: str
    profile: str
    branch: str
    remote: str
    remote_url: str
    read_remote_url: str
    main_repo_dir: Path
    worktree_dir: Path
    repo_wallpapers_override: Path | None = None

    @classmethod
    def from_env(cls) -> SyncPaths:
        home = Path(os.environ.get("HOME", str(Path.home()))).expanduser()
        xdg_config_home = _env_path("XDG_CONFIG_HOME", home / ".config")
        xdg_state_home = _env_path("XDG_STATE_HOME", home / ".local" / "state")
        xdg_data_home = _env_path("XDG_DATA_HOME", home / ".local" / "share")

        # Match Noctalia's FileUtils::applicationXdgDir precedence exactly:
        # NOCTALIA_<SUFFIX> + "/noctalia", else XDG_<SUFFIX> + "/noctalia".
        noctalia_config_dir = _env_path("NOCTALIA_CONFIG_HOME", xdg_config_home) / "noctalia"
        noctalia_state_dir = _env_path("NOCTALIA_STATE_HOME", xdg_state_home) / "noctalia"

        luciole_config_dir = xdg_config_home / "luciole"

        host = os.environ.get("NIX_CONFIG_STATE_HOST", "").strip() or os.uname().nodename or "inspiron-7620"
        profile = os.environ.get("NIX_CONFIG_STATE_PROFILE", "").strip() or "nun"
        branch = os.environ.get("NIX_CONFIG_STATE_BRANCH", "").strip() or f"state/{host}"
        remote = os.environ.get("NIX_CONFIG_STATE_REMOTE", "").strip() or "origin"
        remote_url = os.environ.get("NIX_CONFIG_STATE_REMOTE_URL", "").strip() or "git@github.com:minhqng/nix-config.git"
        read_remote_url = os.environ.get("NIX_CONFIG_STATE_READ_URL", "").strip() or derive_public_read_url(remote_url)

        main_repo_dir = _env_path("NIX_CONFIG_REPO", home / "Projects" / "nix-config")
        sync_state_dir = _env_path("NIX_CONFIG_STATE_DIR", xdg_state_home / "nix-config-state")
        worktree_default = sync_state_dir / "worktrees" / host
        worktree_dir = _env_path("NIX_CONFIG_STATE_WORKTREE", worktree_default)

        synced_wp_default = xdg_data_home / "noctalia" / "synced-wallpapers"
        synced_wallpapers_dir = _env_path("NIX_CONFIG_SYNCED_WALLPAPERS_DIR", synced_wp_default)

        wp_override_raw = os.environ.get("NIX_CONFIG_REPO_WALLPAPERS", "").strip()
        repo_wallpapers_override = Path(wp_override_raw).expanduser() if wp_override_raw else None

        return cls(
            home=home,
            xdg_config_home=xdg_config_home,
            xdg_state_home=xdg_state_home,
            xdg_data_home=xdg_data_home,
            noctalia_config_dir=noctalia_config_dir,
            noctalia_state_dir=noctalia_state_dir,
            noctalia_config_toml=noctalia_config_dir / "config.toml",
            noctalia_settings_toml=noctalia_state_dir / "settings.toml",
            noctalia_palettes_dir=noctalia_config_dir / "palettes",
            luciole_config_dir=luciole_config_dir,
            luciole_config_toml=luciole_config_dir / "config.toml",
            luciole_settings_toml=luciole_config_dir / "settings.toml",
            sync_state_dir=sync_state_dir,
            runtime_json=sync_state_dir / "runtime.json",
            lock_file=sync_state_dir / "sync.lock",
            backups_dir=sync_state_dir / "backups",
            synced_wallpapers_dir=synced_wallpapers_dir,
            host=host,
            profile=profile,
            branch=branch,
            remote=remote,
            remote_url=remote_url,
            read_remote_url=read_remote_url,
            main_repo_dir=main_repo_dir,
            worktree_dir=worktree_dir,
            repo_wallpapers_override=repo_wallpapers_override,
        )


def discover_repo_wallpapers_root(paths: SyncPaths) -> Path | None:
    """Resolve the active workstation's repository wallpaper root directory."""
    if paths.repo_wallpapers_override and paths.repo_wallpapers_override.is_dir():
        return paths.repo_wallpapers_override

    if paths.noctalia_config_toml.is_file():
        try:
            cfg = tomllib.loads(paths.noctalia_config_toml.read_text(encoding="utf-8"))
            wp = cfg.get("wallpaper", {})
            if isinstance(wp, dict):
                default_tbl = wp.get("default", {})
                if isinstance(default_tbl, dict):
                    raw_default = default_tbl.get("path")
                    if isinstance(raw_default, str) and raw_default:
                        candidate = Path(raw_default).parent.parent
                        if candidate.is_dir():
                            return candidate
                raw_dir = wp.get("directory")
                if isinstance(raw_dir, str) and raw_dir:
                    candidate = Path(raw_dir).parent
                    if candidate.is_dir():
                        return candidate
        except (OSError, tomllib.TOMLDecodeError):
            pass

    repo_assets = paths.main_repo_dir / "assets" / "wallpapers"
    if repo_assets.is_dir():
        return repo_assets
    return None
