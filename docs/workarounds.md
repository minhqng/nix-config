# Scoped Workarounds & Design Decisions

Every non-obvious workaround below records scope, validation, and explicit removal conditions.

## 1. Secret Portal Explicit Mapping Under Umbriel

- **Problem**: `gnome-keyring-50.0`'s `/share/xdg-desktop-portal/portals/gnome-keyring.portal` declares `UseIn=gnome`, which omits `umbriel`.
- **Affected component**: [`profiles/desktop-nun.nix`](../profiles/desktop-nun.nix) (`xdg.portal.config.umbriel`).
- **Root cause**: Observed directly in built `/nix/store/...-gnome-keyring-50.0/share/xdg-desktop-portal/portals/gnome-keyring.portal` (`UseIn=gnome`).
- **Implementation**: Explicitly set `"org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];` in `xdg.portal.config.umbriel` so `/etc/xdg/xdg-desktop-portal/umbriel-portals.conf` routes Secret portal requests to GNOME Keyring in NUN.
- **Scope**: NUN desktop profile only.
- **Validation**: Verified generated `/etc/xdg/xdg-desktop-portal/umbriel-portals.conf`; runtime verification via desktop portal Secret calls pending boot.
- **Removal condition**: Remove once upstream `gnome-keyring.portal` drops `UseIn=gnome` or adds `umbriel`.

## 2. Lotus `uinput_proxy` Scoped Strictly to GNOME

- **Problem**: `fcitx5-lotus` requires `fcitx5-lotus-server@minhqng.service` (`User=uinput_proxy`, `Group=input`) on Wayland compositors lacking `zwp_virtual_keyboard_v1`, granting `uinput_proxy` broad `input` group read access.
- **Affected component**: [`profiles/desktop-gnome.nix`](../profiles/desktop-gnome.nix) vs [`profiles/desktop-nun.nix`](../profiles/desktop-nun.nix).
- **Root cause**: Verified in upstream Umbriel (`zwp_virtual_keyboard_v1` + `zwp_input_method_v2` implemented) and `fcitx5-lotus` v6.1.1 (`LotusWlrVirtualKeyboard` disables `uinput` server requirement when virtual keyboard protocol is available). GNOME Mutter only implements `text-input-v3`.
- **Implementation**: Enable `uinput_proxy`, `hardware.uinput`, `fcitx5-lotus-server@minhqng.service`, and IM-module env vars exclusively inside `profiles/desktop-gnome.nix`. NUN sets `fcitx5.waylandFrontend = true` with zero `uinput` server or `input`-group exposure.
- **Scope**: GNOME specialisation/profile only.
- **Validation**: Confirmed `fcitx5-lotus-server@minhqng.service`, `uinput_proxy`, `GTK_IM_MODULE`, and `QT_IM_MODULE` are absent from `result-nun` and present in `result-gnome`; runtime Vietnamese preedit/telex behavior pending interactive test.
- **Removal condition**: Remove GNOME `uinput_proxy` if GNOME Mutter gains `zwp_virtual_keyboard_v1` + `zwp_input_method_v2` support.

## 3. Generic Active-Seat `uaccess` Rule for WebHID

- **Problem**: Browsers and WebHID apps require unprivileged active-seat access to `/dev/hidraw*` for keyboards/mice without curating an ever-changing VID/PID list.
- **Affected component**: [`modules/nixos/hardware/webhid.nix`](../modules/nixos/hardware/webhid.nix).
- **Root cause**: Built-in systemd `70-uaccess.rules` only tags specific security/AV/wallet HID categories with `uaccess`.
- **Implementation**: Package `70-webhid-uaccess.rules` (sorted right after `70-uaccess.rules` and before `71-seat.rules` / `73-seat-late.rules`) applying `TAG+="uaccess"` to `SUBSYSTEM=="hidraw"`, explicitly excluding `ID_SECURITY_TOKEN`, `ID_SMARTCARD_READER`, and `ID_HARDWARE_WALLET` so security-device rules stay authoritative.
- **Trade-off / Risk**: Active-seat user processes receive broader `hidraw` access than per-device VID/PID rules would grant; `0666` world-writable rules and input-device `event*` blanket access are deliberately avoided.
- **Validation**: Verified rule presence and ordering in `result-nun/etc/udev/rules.d/70-webhid-uaccess.rules`; live `getfacl /dev/hidraw*` and WebHID browser prompt pending boot.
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
