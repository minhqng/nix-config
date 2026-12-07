"""Isolated Git worktree management and safe fast-forward remote sync."""

from __future__ import annotations

import datetime
import io
import json
import os
import re
import subprocess
import tarfile
from dataclasses import dataclass
from pathlib import Path
from typing import Literal

from .paths import SyncPaths, derive_public_read_url

_GITHUB_URL_RE = re.compile(r"^(?:https://github\.com/|ssh://git@github\.com/|git@github\.com:)(?P<repo>[^/\s]+/[^/\s]+?)(?:\.git)?/?$")


class GitSyncError(RuntimeError):
    """Raised when local Git worktree state cannot be prepared safely."""


@dataclass(frozen=True)
class PushOutcome:
    status: Literal["pushed", "up_to_date", "offline", "auth_failed", "diverged", "no_remote", "uninitialized"]
    message: str
    head_commit: str | None = None
    remote_commit: str | None = None


def _git_env(timeout_sec: int = 8) -> dict[str, str]:
    env = os.environ.copy()
    env["GIT_TERMINAL_PROMPT"] = "0"
    env["GIT_PAGER"] = "cat"
    env["LC_ALL"] = "C"
    env.setdefault(
        "GIT_SSH_COMMAND",
        f"ssh -o BatchMode=yes -o ConnectTimeout={timeout_sec} -o ServerAliveInterval=3 -o ServerAliveCountMax=2",
    )
    return env


def _run_git(
    args: list[str],
    *,
    cwd: Path,
    timeout_sec: int = 12,
    check: bool = True,
) -> subprocess.CompletedProcess[str]:
    cmd = ["git", "-C", str(cwd), *args]
    try:
        proc = subprocess.run(
            cmd,
            env=_git_env(timeout_sec=max(2, min(timeout_sec, 10))),
            capture_output=True,
            text=True,
            timeout=timeout_sec,
            check=False,
        )
    except subprocess.TimeoutExpired as exc:
        if check:
            raise GitSyncError(f"git {' '.join(args)} timed out after {timeout_sec}s") from exc
        return subprocess.CompletedProcess(cmd, returncode=124, stdout="", stderr=f"Connection timed out after {timeout_sec}s")
    except OSError as exc:
        if check:
            raise GitSyncError(f"git {' '.join(args)} failed: {exc}") from exc
        return subprocess.CompletedProcess(cmd, returncode=127, stdout="", stderr=str(exc))

    if check and proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise GitSyncError(f"git {' '.join(args)} failed: {detail}")
    return proc


def _worktree_is_valid(worktree: Path) -> bool:
    return worktree.is_dir() and (worktree / ".git").exists()


def _has_head_commit(repo_dir: Path) -> bool:
    proc = _run_git(["rev-parse", "--verify", "HEAD"], cwd=repo_dir, check=False)
    return proc.returncode == 0


def has_head_commit(paths: SyncPaths) -> bool:
    """Return True if the state worktree exists and has at least one commit."""
    return _worktree_is_valid(paths.worktree_dir) and _has_head_commit(paths.worktree_dir)


def _github_repo_slug(url: str) -> str | None:
    m = _GITHUB_URL_RE.match(url.strip())
    return m.group("repo").lower() if m else None


def _configured_remote_url(repo_dir: Path, remote: str, *, push: bool = False) -> str | None:
    args = ["remote", "get-url", "--push", remote] if push else ["remote", "get-url", remote]
    proc = _run_git(args, cwd=repo_dir, check=False)
    if proc.returncode != 0:
        return None
    val = proc.stdout.strip()
    return val or None


def _resolve_read_target(repo_dir: Path, paths: SyncPaths) -> str | None:
    """Use unauthenticated HTTPS for public GitHub snapshot reads without altering main repo config."""
    configured = _configured_remote_url(repo_dir, paths.remote, push=False)
    if configured is None:
        return None
    derived_default_read = derive_public_read_url(paths.remote_url)
    if paths.read_remote_url != derived_default_read and configured == paths.remote_url:
        return paths.read_remote_url
    return derive_public_read_url(configured)


def _resolve_push_target(repo_dir: Path, paths: SyncPaths) -> tuple[str, bool]:
    """Use configured authenticated remote (or SSH remote_url if main was cloned via public HTTPS)."""
    configured_push = _configured_remote_url(repo_dir, paths.remote, push=True)
    if configured_push is None:
        return (paths.remote, False)
    if (
        configured_push.startswith("https://github.com/")
        and paths.remote_url.startswith(("git@github.com:", "ssh://git@github.com/"))
        and _github_repo_slug(configured_push) == _github_repo_slug(paths.remote_url)
    ):
        return (paths.remote_url, True)
    return (paths.remote, False)


def ensure_worktree(paths: SyncPaths, *, fetch_remote: bool = False, network_timeout: int = 8) -> bool:
    """Ensure isolated state worktree exists on branch `state/<host>`.

    Returns True if a state branch with at least one commit is checked out cleanly.
    """
    if _worktree_is_valid(paths.worktree_dir):
        head_branch = _run_git(["symbolic-ref", "--short", "HEAD"], cwd=paths.worktree_dir, check=False)
        if head_branch.returncode == 0 and head_branch.stdout.strip() != paths.branch:
            raise GitSyncError(
                f"Worktree at {paths.worktree_dir} is on unexpected branch '{head_branch.stdout.strip()}' "
                f"instead of '{paths.branch}'"
            )
        return _has_head_commit(paths.worktree_dir)

    paths.worktree_dir.parent.mkdir(parents=True, exist_ok=True)
    if paths.worktree_dir.exists() and not any(paths.worktree_dir.iterdir()):
        paths.worktree_dir.rmdir()

    main_git = paths.main_repo_dir / ".git"
    if main_git.exists():
        _run_git(["worktree", "prune", "--expire", "now"], cwd=paths.main_repo_dir, check=False)
        if fetch_remote:
            read_target = _resolve_read_target(paths.main_repo_dir, paths) or paths.read_remote_url
            _run_git(
                ["fetch", read_target, f"refs/heads/{paths.branch}:refs/remotes/{paths.remote}/{paths.branch}"],
                cwd=paths.main_repo_dir,
                timeout_sec=network_timeout,
                check=False,
            )

        local_ref = f"refs/heads/{paths.branch}"
        remote_ref = f"refs/remotes/{paths.remote}/{paths.branch}"
        has_local = _run_git(["show-ref", "--verify", local_ref], cwd=paths.main_repo_dir, check=False).returncode == 0
        has_remote = (
            _run_git(["show-ref", "--verify", remote_ref], cwd=paths.main_repo_dir, check=False).returncode == 0
        )

        if has_local:
            _run_git(["worktree", "add", str(paths.worktree_dir), paths.branch], cwd=paths.main_repo_dir)
            return True
        if has_remote:
            _run_git(["branch", paths.branch, remote_ref], cwd=paths.main_repo_dir)
            _run_git(["worktree", "add", str(paths.worktree_dir), paths.branch], cwd=paths.main_repo_dir)
            return True

        # Initialize clean unborn branch without touching the main checkout.
        _run_git(
            ["worktree", "add", "--orphan", "-b", paths.branch, str(paths.worktree_dir)],
            cwd=paths.main_repo_dir,
        )
        return False

    # Standalone clone fallback for fresh installs where full repo is absent (uses anonymous read URL).
    if fetch_remote:
        try:
            clone_proc = subprocess.run(
                [
                    "git",
                    "clone",
                    "--branch",
                    paths.branch,
                    "--single-branch",
                    "--depth",
                    "50",
                    paths.read_remote_url,
                    str(paths.worktree_dir),
                ],
                env=_git_env(timeout_sec=network_timeout),
                capture_output=True,
                text=True,
                timeout=network_timeout + 5,
                check=False,
            )
            if clone_proc.returncode == 0:
                if paths.read_remote_url != paths.remote_url:
                    _run_git(
                        ["remote", "set-url", "--push", paths.remote, paths.remote_url],
                        cwd=paths.worktree_dir,
                        check=False,
                    )
                return True
        except (subprocess.TimeoutExpired, OSError):
            pass

        # Clean up any partial directory left by an interrupted clone.
        if paths.worktree_dir.exists() and not (paths.worktree_dir / ".git").exists():
            for child in sorted(paths.worktree_dir.rglob("*"), reverse=True):
                if child.is_dir() and not child.is_symlink():
                    child.rmdir()
                else:
                    child.unlink()
            paths.worktree_dir.rmdir()

    paths.worktree_dir.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["git", "init", "-b", paths.branch, str(paths.worktree_dir)],
        env=_git_env(),
        capture_output=True,
        text=True,
        check=True,
    )
    _run_git(["remote", "add", paths.remote, paths.read_remote_url], cwd=paths.worktree_dir, check=False)
    if paths.read_remote_url != paths.remote_url:
        _run_git(["remote", "set-url", "--push", paths.remote, paths.remote_url], cwd=paths.worktree_dir, check=False)
    return False


def get_head_commit(paths: SyncPaths) -> str | None:
    if not _worktree_is_valid(paths.worktree_dir):
        return None
    proc = _run_git(["rev-parse", "HEAD"], cwd=paths.worktree_dir, check=False)
    return proc.stdout.strip() if proc.returncode == 0 else None


def export_revision_tree(paths: SyncPaths, rev: str, dest_dir: Path) -> str:
    """Safely extract a historical state commit tree into dest_dir without mutating the branch."""
    if not _worktree_is_valid(paths.worktree_dir):
        raise GitSyncError("State worktree is not initialized; run with --fetch first")
    clean_rev = rev.strip()
    if not clean_rev or clean_rev.startswith("-"):
        raise GitSyncError(f"Invalid Git revision specifier: {rev!r}")
    sha_proc = _run_git(["rev-parse", "--verify", f"{clean_rev}^{{commit}}"], cwd=paths.worktree_dir, check=False)
    if sha_proc.returncode != 0:
        raise GitSyncError(f"Unknown snapshot revision '{clean_rev}': {(sha_proc.stderr or sha_proc.stdout).strip()}")
    commit_sha = sha_proc.stdout.strip()

    arch = subprocess.run(
        ["git", "-C", str(paths.worktree_dir), "archive", "--format=tar", commit_sha],
        env=_git_env(),
        capture_output=True,
        timeout=15,
        check=False,
    )
    if arch.returncode != 0:
        raise GitSyncError(f"git archive {commit_sha} failed: {arch.stderr.decode('utf-8', errors='replace').strip()}")

    dest_real = dest_dir.resolve()
    with tarfile.open(fileobj=io.BytesIO(arch.stdout), mode="r:") as tf:
        for member in tf.getmembers():
            if not (member.isreg() or member.isdir()):
                raise GitSyncError(f"Refusing non-regular entry in historical snapshot: {member.name}")
            rel = Path(member.name)
            if rel.is_absolute() or ".." in rel.parts:
                raise GitSyncError(f"Refusing unsafe path in historical snapshot: {member.name}")
            target = (dest_real / rel).resolve()
            if target != dest_real and dest_real not in target.parents:
                raise GitSyncError(f"Refusing escaping path in historical snapshot: {member.name}")
            if member.isdir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                extracted = tf.extractfile(member)
                if extracted is None:
                    raise GitSyncError(f"Unable to read archived member: {member.name}")
                with extracted:
                    target.write_bytes(extracted.read())
    return commit_sha


def read_committed_content_hash(paths: SyncPaths) -> str | None:
    manifest_file = paths.worktree_dir / "manifest.json"
    if not manifest_file.is_file():
        return None
    try:
        data = json.loads(manifest_file.read_text(encoding="utf-8"))
        val = data.get("content_hash")
        return str(val) if isinstance(val, str) else None
    except (OSError, json.JSONDecodeError):
        return None


def stage_and_commit_snapshot(
    paths: SyncPaths,
    files: dict[str, bytes],
    *,
    content_hash: str,
    commit_message: str,
) -> tuple[bool, str | None]:
    """Synchronize snapshot files inside worktree_dir cleanly and commit if content changed.

    Returns (created_new_commit, head_commit_sha).
    """
    ensure_worktree(paths, fetch_remote=False)

    existing_hash = read_committed_content_hash(paths)
    has_head = _has_head_commit(paths.worktree_dir)

    # Check both content_hash and actual file tree parity (ignoring manifest.json captured_at).
    if has_head and existing_hash == content_hash:
        all_match = True
        for rel, expected in files.items():
            if rel == "manifest.json":
                continue
            target = paths.worktree_dir / rel
            if not target.is_file() or target.read_bytes() != expected:
                all_match = False
                break
        if all_match:
            return (False, get_head_commit(paths))

    # Remove stale tracked/untracked snapshot entries (never touching root .git file/dir).
    managed_rel_paths = set(files.keys())
    for root, dirs, filenames in os.walk(paths.worktree_dir, topdown=True):
        dirs[:] = [d for d in dirs if d != ".git"]
        root_path = Path(root)
        for fname in filenames:
            if root_path == paths.worktree_dir and fname == ".git":
                continue
            full = root_path / fname
            rel = full.relative_to(paths.worktree_dir).as_posix()
            if rel not in managed_rel_paths:
                full.unlink()
        for d in list(dirs):
            dpath = root_path / d
            if dpath.is_dir() and not any(dpath.iterdir()):
                dpath.rmdir()

    # Atomically write all target files cleanly.
    for rel, raw_bytes in files.items():
        target = paths.worktree_dir / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        tmp = target.with_name(f".{target.name}.tmp.{os.getpid()}")
        tmp.write_bytes(raw_bytes)
        os.replace(tmp, target)

    # Prune now-empty directories.
    for dirpath, _dirnames, _filenames in os.walk(paths.worktree_dir, topdown=False):
        dp = Path(dirpath)
        if dp == paths.worktree_dir or ".git" in dp.parts:
            continue
        if dp.is_dir() and not any(dp.iterdir()):
            dp.rmdir()

    _run_git(["add", "-A", "."], cwd=paths.worktree_dir)
    status_proc = _run_git(["status", "--porcelain"], cwd=paths.worktree_dir)
    if has_head and not status_proc.stdout.strip():
        return (False, get_head_commit(paths))

    # Ensure deterministic non-empty author identity even in rescue/fresh bootstrap.
    name_proc = _run_git(["config", "user.name"], cwd=paths.worktree_dir, check=False)
    email_proc = _run_git(["config", "user.email"], cwd=paths.worktree_dir, check=False)
    commit_cmd: list[str] = []
    if not name_proc.stdout.strip():
        commit_cmd.extend(["-c", "user.name=minhqng"])
    if not email_proc.stdout.strip():
        commit_cmd.extend(["-c", "user.email=minhnq.181005@gmail.com"])
    commit_cmd.extend(["commit", "--no-gpg-sign", "-m", commit_message])

    _run_git(commit_cmd, cwd=paths.worktree_dir)
    return (True, get_head_commit(paths))


def _classify_git_network_error(stderr: str) -> Literal["offline", "auth_failed", "no_remote"]:
    low = stderr.lower()
    if any(tok in low for tok in ("does not appear to be a git repository", "no such remote")):
        return "no_remote"
    if any(
        tok in low
        for tok in (
            "could not resolve",
            "unable to access",
            "failed to connect",
            "network is unreachable",
            "timed out",
            "connection refused",
        )
    ):
        return "offline"
    if any(
        tok in low
        for tok in (
            "permission denied",
            "publickey",
            "could not read from remote",
            "could not read username",
            "terminal prompts disabled",
            "authentication failed",
            "host key",
            "sign_and_send_pubkey",
        )
    ):
        return "auth_failed"
    return "offline"


def _remote_branch_exists(paths: SyncPaths, timeout_sec: int) -> tuple[bool | None, PushOutcome | None]:
    """Query origin branch ref cleanly via anonymous read URL (when public) using git ls-remote."""
    read_target = _resolve_read_target(paths.worktree_dir, paths)
    if read_target is None:
        return (None, PushOutcome(status="no_remote", message=f"Git remote '{paths.remote}' is not configured"))

    try:
        proc = subprocess.run(
            ["git", "-C", str(paths.worktree_dir), "ls-remote", "--heads", read_target, f"refs/heads/{paths.branch}"],
            env=_git_env(timeout_sec=timeout_sec),
            capture_output=True,
            text=True,
            timeout=timeout_sec + 3,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return (None, PushOutcome(status="offline", message="Remote reachability check timed out"))
    except OSError as exc:
        return (None, PushOutcome(status="offline", message=str(exc)))

    if proc.returncode != 0:
        err_kind = _classify_git_network_error(proc.stderr)
        return (None, PushOutcome(status=err_kind, message=(proc.stderr or proc.stdout).strip()))
    return (bool(proc.stdout.strip()), None)


def pull_remote_if_safe(paths: SyncPaths, *, timeout_sec: int = 8) -> PushOutcome:
    """Fetch remote state/<host> and fast-forward local worktree if local has no divergent commits."""
    if not _worktree_is_valid(paths.worktree_dir):
        ensure_worktree(paths, fetch_remote=True, network_timeout=timeout_sec)

    head = get_head_commit(paths)
    read_target = _resolve_read_target(paths.worktree_dir, paths)
    if read_target is None:
        return PushOutcome(status="no_remote", message=f"Git remote '{paths.remote}' is not configured", head_commit=head)

    exists, err_outcome = _remote_branch_exists(paths, timeout_sec)
    if err_outcome is not None:
        return PushOutcome(status=err_outcome.status, message=err_outcome.message, head_commit=head)
    if not exists:
        return PushOutcome(status="up_to_date", message="Remote state branch does not exist yet", head_commit=head)

    fetch = _run_git(
        ["fetch", read_target, f"refs/heads/{paths.branch}:refs/remotes/{paths.remote}/{paths.branch}"],
        cwd=paths.worktree_dir,
        timeout_sec=timeout_sec + 3,
        check=False,
    )
    if fetch.returncode != 0:
        err_kind = _classify_git_network_error(fetch.stderr)
        return PushOutcome(status=err_kind, message=fetch.stderr.strip(), head_commit=head)

    remote_ref = f"refs/remotes/{paths.remote}/{paths.branch}"
    remote_sha = _run_git(["rev-parse", remote_ref], cwd=paths.worktree_dir).stdout.strip()
    if not head:
        _run_git(["checkout", "-B", paths.branch, remote_ref], cwd=paths.worktree_dir)
        return PushOutcome(status="pushed", message="Initialized worktree from remote snapshot", head_commit=remote_sha, remote_commit=remote_sha)

    if head == remote_sha:
        return PushOutcome(status="up_to_date", message="Worktree matches remote", head_commit=head, remote_commit=remote_sha)

    counts = _run_git(["rev-list", "--left-right", "--count", f"HEAD...{remote_ref}"], cwd=paths.worktree_dir).stdout.split()
    ahead, behind = int(counts[0]), int(counts[1])
    if ahead == 0 and behind > 0:
        _run_git(["merge", "--ff-only", remote_ref], cwd=paths.worktree_dir)
        return PushOutcome(
            status="pushed",
            message=f"Fast-forwarded local worktree by {behind} commit(s)",
            head_commit=remote_sha,
            remote_commit=remote_sha,
        )
    if ahead > 0 and behind == 0:
        return PushOutcome(status="up_to_date", message=f"Local ahead by {ahead} commit(s)", head_commit=head, remote_commit=remote_sha)

    return PushOutcome(
        status="diverged",
        message=f"Diverged: local is ahead {ahead} and behind {behind} commit(s) vs {paths.remote}/{paths.branch}",
        head_commit=head,
        remote_commit=remote_sha,
    )


def push_fast_forward(paths: SyncPaths, *, timeout_sec: int = 8) -> PushOutcome:
    """Safely push state/<host> fast-forward to remote without overwriting or force-pushing."""
    if not _worktree_is_valid(paths.worktree_dir) or not _has_head_commit(paths.worktree_dir):
        return PushOutcome(status="uninitialized", message="No local state commit yet to push")

    head = get_head_commit(paths)
    read_target = _resolve_read_target(paths.worktree_dir, paths)
    if read_target is None:
        return PushOutcome(status="no_remote", message=f"Git remote '{paths.remote}' is not configured", head_commit=head)

    exists, err_outcome = _remote_branch_exists(paths, timeout_sec)
    if err_outcome is not None:
        return PushOutcome(status=err_outcome.status, message=err_outcome.message, head_commit=head)

    remote_sha: str | None = None
    if exists:
        fetch = _run_git(
            ["fetch", read_target, f"refs/heads/{paths.branch}:refs/remotes/{paths.remote}/{paths.branch}"],
            cwd=paths.worktree_dir,
            timeout_sec=timeout_sec + 3,
            check=False,
        )
        if fetch.returncode != 0:
            err_kind = _classify_git_network_error(fetch.stderr)
            return PushOutcome(status=err_kind, message=fetch.stderr.strip(), head_commit=head)

        remote_ref = f"refs/remotes/{paths.remote}/{paths.branch}"
        remote_sha = _run_git(["rev-parse", remote_ref], cwd=paths.worktree_dir).stdout.strip()
        if head == remote_sha:
            return PushOutcome(status="up_to_date", message="Remote already up to date", head_commit=head, remote_commit=remote_sha)

        counts = _run_git(["rev-list", "--left-right", "--count", f"HEAD...{remote_ref}"], cwd=paths.worktree_dir).stdout.split()
        ahead, behind = int(counts[0]), int(counts[1])
        if ahead == 0 and behind > 0:
            return PushOutcome(
                status="up_to_date",
                message="Remote has newer commits (local has no unpushed commits)",
                head_commit=head,
                remote_commit=remote_sha,
            )
        if ahead > 0 and behind > 0:
            ts = datetime.datetime.now(datetime.UTC).strftime("%Y%m%dT%H%M%SZ")
            backup_ref = f"refs/backups/state-conflict-{ts}"
            _run_git(["update-ref", backup_ref, head or "HEAD"], cwd=paths.worktree_dir, check=False)
            return PushOutcome(
                status="diverged",
                message=(
                    f"Remote {paths.branch} diverged ({ahead} local, {behind} remote commits). "
                    f"Local commit preserved at {backup_ref}; refusing non-fast-forward push."
                ),
                head_commit=head,
                remote_commit=remote_sha,
            )

    push_target, is_explicit_url = _resolve_push_target(paths.worktree_dir, paths)
    push_proc = _run_git(
        ["push", push_target, f"HEAD:refs/heads/{paths.branch}"],
        cwd=paths.worktree_dir,
        timeout_sec=timeout_sec + 5,
        check=False,
    )

    if push_proc.returncode != 0:
        err = push_proc.stderr.strip()
        if "non-fast-forward" in err.lower() or "fetch first" in err.lower():
            return PushOutcome(status="diverged", message=f"Push rejected as non-fast-forward: {err}", head_commit=head)
        err_kind = _classify_git_network_error(err)
        return PushOutcome(status=err_kind, message=err, head_commit=head, remote_commit=remote_sha)

    if is_explicit_url and head:
        _run_git(["update-ref", f"refs/remotes/{paths.remote}/{paths.branch}", head], cwd=paths.worktree_dir, check=False)

    return PushOutcome(
        status="pushed",
        message=f"Pushed {paths.branch} ({(head or '')[:10]}) to {paths.remote}",
        head_commit=head,
        remote_commit=head,
    )
