# Scoped Workarounds & Design Decisions

Every non-obvious workaround below records scope, validation, and explicit removal conditions.

## 1. Secret Portal Explicit Mapping Under Umbriel

- **Problem**: `gnome-keyring-50.0`'s `/share/xdg-desktop-portal/portals/gnome-keyring.portal` declares `UseIn=gnome`, which omits `umbriel`.
- **Affected component**: [`profiles/desktop-nun.nix`](../profiles/desktop-nun.nix) (`xdg.portal.config.umbriel`).
- **Root cause**: Observed directly in built `/nix/store/...-gnome-keyring-50.0/share/xdg-desktop-portal/portals/gnome-keyring.portal` (`UseIn=gnome`).
- **Implementation**: Explicitly set `"org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];` in `xdg.portal.config.umbriel` so `/etc/xdg/xdg-desktop-portal/umbriel-portals.conf` routes Secret portal requests to GNOME Keyring in NUN.
- **Scope**: NUN desktop profile only.
- **Validation**: Verified generated `/etc/xdg/xdg-desktop-portal/umbriel-portals.conf` and live D-Bus `org.freedesktop.secrets` exposing `org.freedesktop.impl.portal.Secret` (`RetrieveSecret`) plus `secret-tool` round-trip in booted Gen 9 NUN.
- **Removal condition**: Remove once upstream `gnome-keyring.portal` drops `UseIn=gnome` or adds `umbriel`.

## 2. Lotus `uinput_proxy` Scoped Strictly to GNOME

- **Problem**: `fcitx5-lotus` requires `fcitx5-lotus-server@minhqng.service` (`User=uinput_proxy`, `Group=input`) on Wayland compositors lacking `zwp_virtual_keyboard_v1`, granting `uinput_proxy` broad `input` group read access.
- **Affected component**: [`profiles/desktop-gnome.nix`](../profiles/desktop-gnome.nix) vs [`profiles/desktop-nun.nix`](../profiles/desktop-nun.nix).
- **Root cause**: Verified in upstream Umbriel (`zwp_virtual_keyboard_v1` + `zwp_input_method_v2` implemented) and `fcitx5-lotus` v6.1.1 (`LotusWlrVirtualKeyboard` disables `uinput` server requirement when virtual keyboard protocol is available). GNOME Mutter only implements `text-input-v3`.
- **Implementation**: Enable `uinput_proxy`, `hardware.uinput`, `fcitx5-lotus-server@minhqng.service`, and IM-module env vars exclusively inside `profiles/desktop-gnome.nix`. NUN sets `fcitx5.waylandFrontend = true` with zero `uinput` server or `input`-group exposure.
- **Scope**: GNOME specialisation/profile only.
- **Validation**: Confirmed `fcitx5-lotus-server@minhqng.service`, `uinput_proxy`, `GTK_IM_MODULE`, and `QT_IM_MODULE` are absent from `result-nun` and present in `result-gnome`; verified booted Gen 9 NUN (`waylandFrontend`, zero `uinput_proxy`) and booted Gen 9 GNOME (`fcitx5-lotus-server@minhqng.service`, `uinput_proxy`, `Lotus-Uinput-Server`, `GTK_IM_MODULE`/`QT_IM_MODULE=fcitx`, `lotus` addon, `fcitx5-remote -s lotus`); user confirmed interactive Vietnamese preedit/telex acceptance across both desktops (`fcitx5-unikey` fallback removed).
- **Removal condition**: Remove GNOME `uinput_proxy` if GNOME Mutter gains `zwp_virtual_keyboard_v1` + `zwp_input_method_v2` support.

## 3. Generic Active-Seat `uaccess` Rule for WebHID

- **Problem**: Browsers and WebHID apps require unprivileged active-seat access to `/dev/hidraw*` for keyboards/mice without curating an ever-changing VID/PID list.
- **Affected component**: [`modules/nixos/hardware/webhid.nix`](../modules/nixos/hardware/webhid.nix).
- **Root cause**: Built-in systemd `70-uaccess.rules` only tags specific security/AV/wallet HID categories with `uaccess`.
- **Implementation**: Package `70-webhid-uaccess.rules` (sorted right after `70-uaccess.rules` and before `71-seat.rules` / `73-seat-late.rules`) applying `TAG+="uaccess"` to `SUBSYSTEM=="hidraw"`, explicitly excluding `ID_SECURITY_TOKEN`, `ID_SMARTCARD_READER`, and `ID_HARDWARE_WALLET` so security-device rules stay authoritative.
- **Trade-off / Risk**: Active-seat user processes receive broader `hidraw` access than per-device VID/PID rules would grant; `0666` world-writable rules and input-device `event*` blanket access are deliberately avoided.
- **Validation**: Verified rule presence and ordering in `result-nun/etc/udev/rules.d/70-webhid-uaccess.rules` and live `getfacl /dev/hidraw0..6` granting `user:minhqng:rw-` in Gen 9 NUN; browser WebHID prompt pending interactive test.
- **Removal condition**: Replace with per-device rules if threat model changes or upstream browser WebHID mediates per-interface descriptors via portal.

## 4. ONLYOFFICE Copied Font Bundle & Private Font Directory

- **Problem**: `onlyoffice-desktopeditors` runs inside an FHS wrapper and skips symlinked Nix store fonts in font discovery.
- **Affected component**: [`modules/home/applications.nix`](../modules/home/applications.nix).
- **Root cause**: Verified upstream `pkgs/by-name/on/onlyoffice-desktopeditors/package.nix` (`onlyoffice-fonts-dir` copies non-symlink font files passed via `extraFontPackages`).
- **Implementation**: Override `onlyoffice-desktopeditors` with `extraFontPackages` containing core multilingual Nix packages (`carlito`, `caladea`, `inter`, `liberation_ttf`, `noto-fonts`, `noto-fonts-cjk-sans`, `noto-fonts-cjk-serif`, `stix-two`). User private Windows fonts placed in `~/.local/share/fonts/private/` are discovered cleanly without polluting Git or public caches.
- **Scope**: User application package in `modules/home/applications.nix`.
- **Validation**: Verified 275 font files copied into built `/nix/store/...-onlyoffice-fonts-dir`. Runtime document layout verification pending launch.
- **Removal condition**: Remove override if ONLYOFFICE upstream supports symlinked font trees directly.

## 5. Preserving Standard `ls`, VS Code User Config, and Non-FHS Binaries

- **Home Manager `eza`**: `programs.eza` enables `ls`/`ll`/`la` aliases by default; disabled `enableBashIntegration` in [`modules/home/shell.nix`](../modules/home/shell.nix) to preserve standard `ls` semantics.
- **VS Code mutability**: Enabled `mutableExtensionsDir = true`, `mutableUserSettings = true`, and left `argvSettings = { }` in [`modules/home/vscode.nix`](../modules/home/vscode.nix) so existing writable `~/.vscode/argv.json` and future manual user tweaks merge cleanly without Nix store read-only lockouts.
- **`nix-ld` minimal shim**: Enabled `programs.nix-ld.enable = true` with nixpkgs' default library list (`LD_LIBRARY_PATH` kept unset) as a pragmatic fallback for unmodified prebuilt Linux executables when native packaging/devShells are not yet justified.
- **Zoom screen sharing caveat**: Zoom `7.2.5.6661` wraps desktop portals dynamically via `programs.zoom-us`; if Zoom's built-in Wayland screen-sharing shows upstream regressions on Umbriel, use the browser client or GNOME specialisation as supported fallback (tracked in runtime acceptance).

## 6. Noctalia Systemd Ordering Under Umbriel

- **Problem**: Booting NUN (Generation 8) failed to launch Noctalia because `systemd --user` logged `umbriel-session.target: Found ordering cycle: graphical-session.target/start after noctalia.service/start after umbriel-session.target/start - after graphical-session.target` and deleted `noctalia.service/start`.
- **Affected component**: [`profiles/desktop-nun.nix`](../profiles/desktop-nun.nix) (`systemd.user.services.noctalia.after`).
- **Root cause**: Upstream `noctalia`'s NixOS module generates `After=<target>` (`After=umbriel-session.target`) alongside `Before=graphical-session.target`. Meanwhile upstream `umbriel`'s `umbriel-session.target` sets `Wants=graphical-session.target` without `DefaultDependencies=no`, causing systemd to synthesize an implicit `After=graphical-session.target` on `umbriel-session.target`, closing the 3-way cycle. Upstream's non-Nix `assets/noctalia.service.in` explicitly orders `After=umbriel.service` instead.
- **Implementation**: Set `systemd.user.services.noctalia.after = lib.mkForce [ "umbriel.service" ];` in `profiles/desktop-nun.nix`, preserving `WantedBy=umbriel-session.target`, `PartOf=umbriel-session.target`, and `Before=graphical-session.target`.
- **Scope**: NUN desktop profile only.
- **Validation**: Verified cycle-free unit resolution via `systemd-analyze --user verify` against built NUN user units, guarded at evaluation time in [`tests/evaluation.nix`](../tests/evaluation.nix), and confirmed active (`noctalia.service`, `umbriel.service`, `umbriel-session.target`, zero failed units) on booted Gen 9 NUN.
- **Removal condition**: Remove once upstream `noctalia/nix/nixos-module.nix` orders `After=umbriel.service` (instead of `umbriel-session.target`) or upstream `umbriel-session.target` sets `DefaultDependencies=no` (while preserving startup before `graphical-session.target`).

## 7. Noctalia Mutable State Precedence (`~/.local/state/noctalia/settings.toml`)

- **Problem**: Noctalia v5 merges configuration in precedence order `defaults -> /etc/xdg/noctalia -> ~/.config/noctalia/*.toml -> ~/.local/state/noctalia/settings.toml`. In the live Revision 3.0 user state, `settings.toml` (`config_version = 20`) contained `[lockscreen_widgets] enabled = false`, overriding the declarative `[lockscreen_widgets]` clock + login-box design in `modules/home/desktop/nun/noctalia.nix`. Additionally, `LockscreenWidgetsController` auto-writes `settings.toml` at startup whenever `placement_width` / `placement_height` are `<= 0` or `widget_order` differs from runtime outputs.
- **Implementation**: Declared full `placement_width`, `placement_height`, `box_width`, `box_height`, and `widget_order` metadata in [`modules/home/desktop/nun/noctalia.nix`](../modules/home/desktop/nun/noctalia.nix) so `PlacementMapper::remapForOutputChange` stays a clean no-op at boot, backed up `~/.local/state/noctalia` (`drwx------`), temporarily stopped Gen 10's `noctalia.service` during migration so its inotify watcher cannot rewrite `enabled = false`, and stripped only the stale `[lockscreen_widgets]` subtree while preserving `config_version = 20`, `state.toml`, and encrypted stores.
- **Recovery procedure**: Stop `noctalia.service`, restore `settings.toml` from `~/.local/state/noctalia.bak-rev3.0-*`, or revert the declarative lockscreen widget settings as needed.
- **Removal condition**: Stays clean once migrated across reboot to Rev 3.1.

## 8. `noctalia-greeter 1.7.1` Single-Panel vs Multi-Monitor Policy & Keymap Collisions

- **Greeter multi-monitor limit**: Verified in pinned `noctalia-greeter` `1.7.1` documentation (`displays.md`): the greeter either renders the login interface on all enabled connectors (`[output].name` unset, synced scales `eDP-1:1.5; HDMI-A-1:1` and refresh rates `eDP-1:60; HDMI-A-1:100`) or disables unselected connectors at KMS level. Placing the login card on one monitor with a wallpaper-only second monitor is not supported natively without upstream support.
- **Keymap collision resolution**: Remapped screen lock from `Mod+Alt+L` to `Mod+Ctrl+Escape` (paired alongside `Mod+Escape` Session menu) so `Mod+Alt+H/L` owns monitor focus unambiguously; assigned `Mod+Period` cleanly to Noctalia launcher `/emo` picker and relocated consume/expel to `Mod+BracketLeft` / `Mod+BracketRight`.
- **Removal condition**: Re-evaluate greeter secondary-display wallpaper mode if upstream `noctalia-greeter` adds a passive secondary-output option.
