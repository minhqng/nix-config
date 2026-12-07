"""Command-line interface for nix-config-state."""

from __future__ import annotations

import argparse
import json
import sys
from typing import Any

from . import __version__
from .engine import (
    capture_once,
    flush_on_logout,
    get_status,
    mark_dirty,
    push_pending,
    reconcile_login,
    reconcile_periodic,
    restore,
    set_paused,
    sync_now,
)
from .paths import SyncPaths


def _print_status_human(st: dict[str, Any]) -> None:
    print(f"Host / Profile:    {st['host']} ({st['profile']})")
    print(f"Branch / Remote:   {st['branch']} -> {st['remote']} (push={st['remote_url']}, read={st['read_remote_url']})")
    print(f"Worktree:          {st['worktree_dir']} ({'ready' if st['worktree_present'] else 'not initialized'})")
    print(f"HEAD commit:       {st['head_commit'] or 'none'}")
    print(f"Sync paused:       {'YES since ' + str(st['paused_since']) if st['paused'] else 'no'}")
    if st.get("awaiting_initial_restore"):
        print("Initial restore:   awaiting remote snapshot (empty-commit guard active)")
    print(f"Uncaptured edits:  {'yes' if st['dirty_uncaptured'] else 'no'}")
    print(f"Pending push:      {'yes' if st['pending_push'] else 'no'}")
    print(f"Last capture:      {st['last_capture_at'] or 'never'}")
    print(f"Last push:         {st['last_push_at'] or 'never'} (status={st['last_push_status'] or 'none'})")
    if st.get("last_push_error"):
        print(f"Last push error:   {st['last_push_error']}")
    if st.get("last_validation_error"):
        print(f"Validation error:  {st['last_validation_error']}")
    scrubbed = st.get("last_scrubbed") or []
    print(f"Scrubbed keys:     {len(scrubbed)}")
    for entry in scrubbed:
        print(f"  - {entry['path']} [{entry['reason_code']}]: {entry['detail']}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="nix-config-state",
        description="Automated, privacy-sanitized desktop preference synchronization for nix-config.",
    )
    parser.add_argument("--version", action="version", version=f"%(prog)s {__version__}")

    sub = parser.add_subparsers(dest="command", required=True)

    p_status = sub.add_parser("status", help="Show synchronization state, worktree branch, and scrubbed keys")
    p_status.add_argument("--json", action="store_true", help="Emit JSON status output")

    p_sync = sub.add_parser("sync", help="Validate, capture, commit, and fast-forward push immediately")
    p_sync.add_argument("--json", action="store_true", help="Emit JSON result")

    p_pause = sub.add_parser("pause", help="Temporarily pause automatic background capture and push")
    p_pause.add_argument("--json", action="store_true", help="Emit JSON result")

    p_resume = sub.add_parser("resume", help="Resume automatic background capture and push")
    p_resume.add_argument("--json", action="store_true", help="Emit JSON result")

    p_restore = sub.add_parser("restore", help="Restore desktop preferences from synchronized state branch")
    p_restore.add_argument("--fetch", action="store_true", help="Fetch latest snapshot from Git remote before restoring")
    p_restore.add_argument("--force", action="store_true", help="Back up existing local state and overwrite it")
    p_restore.add_argument("--rev", metavar="COMMIT", help="Restore a specific historical snapshot commit or Git ref")
    p_restore.add_argument("--json", action="store_true", help="Emit JSON result")

    # Internal lifecycle subcommands invoked by systemd user units.
    p_cap = sub.add_parser("capture", help=argparse.SUPPRESS)
    p_cap.add_argument("--force", action="store_true")
    p_cap.add_argument("--json", action="store_true")

    p_push = sub.add_parser("push", help=argparse.SUPPRESS)
    p_push.add_argument("--force", action="store_true")
    p_push.add_argument("--json", action="store_true")

    sub.add_parser("mark-dirty", help=argparse.SUPPRESS)
    sub.add_parser("reconcile-periodic", help=argparse.SUPPRESS)
    sub.add_parser("reconcile-login", help=argparse.SUPPRESS)
    sub.add_parser("flush-on-logout", help=argparse.SUPPRESS)

    args = parser.parse_args(argv)
    paths = SyncPaths.from_env()
    as_json = bool(getattr(args, "json", False))

    if args.command == "status":
        st = get_status(paths)
        if as_json:
            print(json.dumps(st, indent=2, sort_keys=True))
        else:
            _print_status_human(st)
        return 0

    if args.command == "pause":
        res = set_paused(paths, True)
        print(json.dumps(res) if as_json else "Paused automatic desktop state synchronization.")
        return 0

    if args.command == "resume":
        res = set_paused(paths, False)
        print(json.dumps(res) if as_json else "Resumed automatic desktop state synchronization.")
        return 0

    if args.command == "mark-dirty":
        res = mark_dirty(paths)
        print(json.dumps(res))
        return 0

    if args.command == "capture":
        res = capture_once(paths, force=args.force)
        if as_json:
            print(json.dumps(res, indent=2))
        else:
            print(f"capture: {res['status']}")
        return 0 if res["status"] not in {"validation_error", "git_error"} else 1

    if args.command == "push":
        res = push_pending(paths, force=args.force)
        if as_json:
            print(json.dumps(res, indent=2))
        else:
            print(f"push: {res['status']} - {res['message']}")
        return 0 if res["status"] in {"pushed", "up_to_date", "offline", "uninitialized", "paused"} else 1

    if args.command == "sync":
        res = sync_now(paths, force=True)
        if as_json:
            print(json.dumps(res, indent=2))
        else:
            cap = res["capture"]
            print(f"Capture: {cap['status']}" + (f" ({cap.get('commit', '')[:10]})" if cap.get("commit") else ""))
            if cap.get("error"):
                print(f"Capture error: {cap['error']}", file=sys.stderr)
            if res["push"]:
                print(f"Push:    {res['push']['status']} - {res['push']['message']}")
        return 0 if res["ok"] else 1

    if args.command == "reconcile-periodic":
        res = reconcile_periodic(paths)
        print(json.dumps(res))
        return 0

    if args.command == "reconcile-login":
        res = reconcile_login(paths)
        print(json.dumps(res))
        # Fail-soft on login so desktop session startup is never blocked.
        return 0

    if args.command == "flush-on-logout":
        res = flush_on_logout(paths)
        print(json.dumps(res))
        return 0

    if args.command == "restore":
        res = restore(paths, fetch=args.fetch, force=args.force, rev=args.rev)
        if as_json:
            print(json.dumps(res, indent=2))
        else:
            print(f"Restore: {res['status']}")
            for k in ("message", "error"):
                if res.get(k):
                    print(res[k], file=sys.stderr if k == "error" else sys.stdout)
        return 0 if res["status"] in {"restored", "no_snapshot"} else 1

    return 2


if __name__ == "__main__":
    raise SystemExit(main())
