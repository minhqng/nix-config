# Desktop Preference Synchronization Runbook

Automated, privacy-sanitized capture and restoration of interactive GUI preferences for the NUN workstation profile (`inspiron-7620`), isolated from GNOME (`specialisation.gnome`) and from declarative system configuration.

---

## 1. Configuration Ownership Layers

| Layer | Location / Mechanism | Owner | Purpose | Public Git Sync |
|---|---|---|---|---|
| **A — Declarative Baseline** | NixOS & Home Manager (`modules/home/desktop/nun/*.nix`) -> `~/.config/noctalia/config.toml`, `~/.config/noctalia/palettes/{MineralJade,Glacier,AurumSlate}.json`, `~/.config/luciole/config.toml` | NixOS / Git (`main`) | System policy, security (`lockscreen.enabled`, `lock_before_suspend`, `polkit`, `idle`), hardware display layout, keybindings, Mineral Jade defaults | Tracked in main Nix source tree |
| **B — Mutable GUI Overrides** | `$NOCTALIA_STATE_HOME/noctalia/settings.toml` (`~/.local/state/noctalia/settings.toml`), `$XDG_CONFIG_HOME/noctalia/palettes/<User>.json`, optional `$XDG_CONFIG_HOME/luciole/settings.toml` | Running Noctalia / Luciole apps (writable regular files, **never** nix-store symlinks) | Personal graphical overrides recorded automatically when customizing via Noctalia Settings; cleared automatically by Noctalia when reset to Layer A defaults | Read-only source for sanitizer; never overwritten during capture |
| **C — Versioned Snapshot** | Dedicated isolated Git worktree (`~/.local/state/nix-config-state/worktrees/inspiron-7620`) on orphan branch `state/inspiron-7620` | `nix-config-state` (`tools/desktop-state-sync/`) | Sanitized TOML overrides, `manifest.json`, portable user custom palettes (`palettes/`), and approved non-repo wallpapers (`wallpapers/`) | Pushed fast-forward to `origin state/inspiron-7620` |
| **D — Private Application State** | `~/.local/state/noctalia/{notification_history.enc,clipboard/,recently_used.json,usage_counts.json,state.toml,plugins/}`, `calendar.*`, personal media (`~/Pictures/`) | Local encrypted home / offline Restic & Btrfs backups (`backup.md`) | Credentials, history, caches, personal photos, local executable hooks | **Excluded permanently** from public Git |

---

## 2. Classification & Sanitization Matrix (Default-Deny)

Every TOML key parsed via `tomllib` in `tools/desktop-state-sync/desktop_state_sync/policy.py` follows a strict default-deny policy:

| Scope | Keys / Patterns | Decision | Handling & Rationale |
|---|---|---|---|
| `config_version` | Integer `1..10000` (checked dynamically against active Noctalia `config validate`) | `ALLOW` | Ensures schema migration fidelity and blocks incompatible future-version restore during OS rollback |
| `theme` | `source`, `builtin`, `community_palette`, `custom_palette`, `wallpaper_scheme`, `mode`, `shell_mode`, `pure_black_dark`, `terminal_colors`, `sync_color_scheme`, `templates.{enable_builtin_templates,builtin_ids,enable_community_templates,community_ids}` | `ALLOW` | Cosmetic theme selection and built-in/community template toggles; excludes `theme.templates.user` hooks (`pre_hook`/`post_hook`) |
| `~/.config/noctalia/palettes/<Name>.json` | Writable regular `.json` user palettes (`^[A-Za-z0-9._-]+$`, `<= 256 KiB`) | `ALLOW` | Synchronized in `palettes/`; HM Nix store symlinks (`MineralJade`, `Glacier`, `AurumSlate`) are skipped and preserved untouched |
| `bar` | `order`, named bars (`position`, `layer`, geometry, opacity, blur, `radius*`, margins, spacing, `start`/`center`/`end` widget lists, `capsule*`, `capsule_group`, `monitor.*`, `dead_zone.click_through`) | `ALLOW_WITH_SANITIZATION` | Preserves widget array order, layout, capsule groups, and built-in `panel-toggle` actions; strips any `"exec ..."` action (`DENY_EXECUTABLE_HOOK`) |
| `widget`, `desktop_widgets`, `lockscreen_widgets` | Built-in widget layout, placement, visual options, labels | `ALLOW_WITH_SANITIZATION` | Rejects plugin widgets (`:` IDs), strips `command`/`exec` fields, sanitizes `custom_image`/`image_path` via Asset Policy, drops user home paths in `sysmon.path` |
| `wallpaper` | Cosmetic settings (`enabled`, `fill_mode`, `fill_color`, `transition*`, `edge_smoothness`, `per_monitor_directories`, `automation.{enabled,interval_seconds,order,recursive,pause_on_fullscreen}`) | `ALLOW_WITH_SANITIZATION` | Normalizes repo wallpapers (`/nix/store/*-wallpapers/...` or `assets/wallpapers/...`) to `@REPO_WALLPAPERS@/<relpath>`, app assets to `@NOCTALIA_ASSET@/<relpath>`, `$XDG_DATA_HOME/noctalia/synced-wallpapers/<rel>` (symlink-free image `<= 25 MiB`) to `@SYNCED_WALLPAPER@/<rel>`; strips `~/Pictures` or external paths (`DENY_LOCAL_PRIVATE_ASSET`) while keeping local `settings.toml` intact |
| `wallpaper` rotation churn | Ephemeral `wallpaper.{default,last,monitors}` path changes when `wallpaper.automation.enabled = true` | `SUPPRESSED_CHURN` | Avoids noisy timer-rotation commits when automation is active; manual changes to other keys or `--force` / `nix-config-state sync` still commit |
| `lockscreen` | `dnd`, `blurred_desktop`, `transition`, `transition_duration`, `edge_smoothness`, `blur_intensity`, `tint_intensity`, `tint_color`, sanitized `wallpaper`/`monitors` | `ALLOW_WITH_SANITIZATION` | Security controls (`enabled`, `lock_before_suspend`, `grace_period_seconds`, `fingerprint`, `allow_empty_password`) remain Layer A (`DENY_SYSTEM_SECURITY`) |
| `shell` | Visual chrome, fonts, panel placement/floating, animations, shadows, launcher UI/pins/providers, window switcher, screen corners, screenshot UI flags | `ALLOW_WITH_SANITIZATION` | Excludes `polkit_agent`, `greeter_sync`, `telemetry_enabled`, `external_ip_enabled`, `offline_mode`, `avatar_path`, `clipboard_*`, `launch_apps_*`, `launcher.dmenu`, `screenshot.{directory,pipe_command}`, `session.{power,actions}`, `privacy` |
| `accessibility`, `backdrop`, `osd`, `notification`, `weather`, `audio`, `brightness`, `battery`, `bluetooth`, `nightlight`, `dock`, `control_center` | Appearance, volume/alert behavior, display, dock toggles (`dock.launcher_custom_image` asset-sanitized) | `ALLOW_WITH_SANITIZATION` | Deep scanner strips `command`/hook/credential fields if encountered |
| `location` | `auto_locate`, `custom_schedule`, `sunset`, `sunrise` | `ALLOW_WITH_SANITIZATION` | Excludes `address`, `latitude`, `longitude` (`DENY_LOCAL_PRIVATE`) |
| `system` | `system.monitor.*` poll intervals & thresholds | `ALLOW_WITH_SANITIZATION` | Excludes hardware-specific `cpu_temp_sensor_path` (`DENY_LOCAL_HARDWARE`) |
| `hot_corners` | `enabled`, `delay_ms`, non-command built-in corner `action` | `ALLOW_WITH_SANITIZATION` | Strips `command` and `"exec ..."` actions |
| `hooks`, `idle`, `storage`, `keybinds`, `plugins`, `plugin_settings`, `calendar`, `include`, `config` | Whole top-level sections | `DENY` | Security, compositor keybinds, untrusted plugins, shell hooks, calendar URLs/certs, or local includes never enter Layer C |
| `luciole` (`~/.config/luciole/settings.toml`) | `schema_version = 1` + portable UI view/sort/column/sidebar/preview/chooser `[browser]` settings | `ALLOW_WITH_SANITIZATION` | Excludes `browser.terminal_command`, `browser.keybinds`, local `default_folder`/`chooser_start_folder` filesystem paths (`DENY_LOCAL_PRIVATE_PATH`), and unknown keys |
| Content / Secret Guard | Every surviving string value & `manifest.json` | `FAIL_CLOSED` | Rejects commit/push if `gitleaks dir --redact --exit-code 1`, PEM headers, API tokens, `.ics`/auth URLs, or `/home/<user>` paths appear anywhere in staged output. **Defense-in-depth note**: `gitleaks` alone does not guarantee complete privacy protection; privacy relies on the combination of default-deny AST allowlisting, symlink/path containment checks, asset allowlists, and manual snapshot review |

---

## 3. Event-Driven Systemd User Lifecycle (NUN Only)

Defined strictly inside [`modules/home/desktop/nun/state-sync.nix`](../../modules/home/desktop/nun/state-sync.nix) (never loaded under GNOME):

1. **Login / Pre-Noctalia Restore (`noctalia-state-restore.service`)**: Runs `Before=noctalia.service` (`After=umbriel.service`, `ConditionEnvironment=XDG_CURRENT_DESKTOP=umbriel`).
   - Preserves existing newer/local `settings.toml` untouched without delaying login on network I/O (local state is authoritative; schedules background debounce/push if dirty).
   - If local `settings.toml` is absent (fresh install / cleared state), fetches `state/inspiron-7620` anonymously via public HTTPS (`https://github.com/minhqng/nix-config.git`, requiring zero SSH credentials), checks compatibility against installed Noctalia/Luciole, verifies no symlink/path traversal, materializes portable assets, and writes `~/.local/state/noctalia/settings.toml` before Noctalia starts.
   - If the machine is offline during initial login, desktop startup proceeds unaffected with Mineral Jade defaults and sets a guard so missing-state recovery **cannot** commit or push an empty snapshot over existing remote preferences.
2. **Watch & Coalesce (`noctalia-state-watch.path` -> `noctalia-state-debounce.service` -> `noctalia-state-debounce.timer`)**:
   - Kernel `inotify` (`PathChanged`) watches `settings.toml`, `luciole/settings.toml`, and `palettes/` (handles atomic temp+rename and absent-to-created transitions with zero polling).
   - `mark-dirty` resets a monotonic **25-second quiet timer** (`restart --no-block noctalia-state-debounce.timer`) so rapid slider/widget bursts coalesce into one capture.
3. **Validate & Local Commit (`noctalia-state-sync.service`)**:
   - Sanitizes Layer B AST -> checks `gitleaks dir` -> validates standalone & merged configs via `noctalia config validate` and `noctalia config export --credentials omit` (plus `luciole config validate` if present) -> commits atomically to `state/inspiron-7620` worktree -> restarts 2-minute batch push (`noctalia-state-push.timer`).
4. **Batched Push & Offline Retry (`noctalia-state-push.timer`, `noctalia-state-reconcile.timer`)**:
   - Batch-publishes queued commits after 2 minutes via authenticated SSH (`git@github.com:minhqng/nix-config.git`, `BatchMode=yes`, fast-forward only, never force-pushes).
   - `reconcile.timer` runs every 3 minutes to catch missed writes and retry deferred offline pushes.
5. **Best-Effort Logout Flush (`noctalia-state-logout.service`)**:
   - Uses `RemainAfterExit=yes` with `ExecStop=... flush-on-logout` (`TimeoutStopSec=5s`) to commit immediate pre-logout edits cleanly without delaying shutdown or logout.

Desktop notifications (`notify-send`) are **silent on routine success** and emitted (rate-limited) only for actionable conditions: validation/secret rejection, stripped personal media/commands, repeated push/auth failures, or remote branch divergence.

---

## 4. Management CLI (`nix-config-state`)

Normal desktop usage requires zero manual commands. For diagnostics or manual maintenance:

```bash
nix-config-state status           # Show worktree commit, pending push state, errors, scrubbed keys
nix-config-state status --json    # Machine-readable diagnostic output
nix-config-state sync             # Immediately validate, commit, and push local overrides
nix-config-state pause            # Pause background capture and remote push
nix-config-state resume           # Resume automatic synchronization
nix-config-state restore --fetch --force  # Fetch latest snapshot, back up current files, and apply
nix-config-state restore --rev HEAD~1 --force  # Recover an earlier historical snapshot safely without rewriting branch history
```

---

## 5. Offline Isolated Tests & Live Acceptance

- **Isolated unit & end-to-end suite** ([`tests/desktop-state-sync/test_state_sync.py`](../../tests/desktop-state-sync/test_state_sync.py)):
  ```bash
  nix develop --no-update-lock-file --command python3 -m unittest -v tests/desktop-state-sync/test_state_sync.py
  ```
- **Live GUI Verification Checklist** (post-activation):
  1. Toggle a benign setting in Noctalia Settings (e.g. bar thickness / clock seconds), confirm immediate apply and automatic commit + push to `origin state/inspiron-7620` within ~3 minutes without touching `/home/minhqng/Projects/nix-config` (`main`).
  2. Reset that setting to default cleanly and verify the key disappears from `state/inspiron-7620:noctalia/settings.toml`.
  3. Select a personal photo from `~/Pictures/` and confirm a local notification warns it stays local while other edits still sync.
  4. Move a shared wallpaper into `~/.local/share/noctalia/synced-wallpapers/`, select it, and verify it syncs under `wallpapers/` on `state/inspiron-7620`.
  5. Temporarily move `~/.local/state/noctalia/settings.toml` aside and restart user session (or run `nix-config-state restore --fetch`) to confirm automatic restoration before Noctalia starts.
