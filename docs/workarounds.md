# Scoped Workarounds & Design Decisions

Every non-obvious workaround below records scope, validation, and explicit removal conditions.

## 1. Lotus `uinput_proxy` for GNOME Mutter

- **Problem**: `fcitx5-lotus` requires `fcitx5-lotus-server@minhqng.service` (`User=uinput_proxy`, `Group=input`) on Wayland compositors lacking `zwp_virtual_keyboard_v1`, whereas normal user `minhqng` must not be granted broad `input` group read access.
- **Affected component**: [`modules/nixos/input-method.nix`](../modules/nixos/input-method.nix).
- **Root cause**: GNOME Mutter implements `text-input-v3` without `zwp_virtual_keyboard_v1` or `zwp_input_method_v2`.
- **Implementation**: Set `i18n.inputMethod.fcitx5.waylandFrontend = false`, enable `hardware.uinput.enable = true`, create dedicated system user `uinput_proxy` (`group = "input"`), load `services.udev.packages` / `systemd.packages = [ pkgs.fcitx5-lotus ]`, and pull in `fcitx5-lotus-server@minhqng.service` under `multi-user.target`.
- **Validation**: Verified in GNOME runtime (`fcitx5-lotus-server@minhqng.service`, `uinput_proxy`, `GTK_IM_MODULE`/`QT_IM_MODULE=fcitx`, `fcitx5-remote -s lotus`) and guarded at evaluation time in [`tests/evaluation.nix`](../tests/evaluation.nix) and [`hosts/inspiron-7620/default.nix`](../hosts/inspiron-7620/default.nix).
- **Removal condition**: Remove `uinput_proxy` and `hardware.uinput` if GNOME Mutter gains `zwp_virtual_keyboard_v1` + `zwp_input_method_v2` support.

## 2. Generic Active-Seat `uaccess` Rule for WebHID

- **Problem**: Browsers and WebHID apps require unprivileged active-seat access to `/dev/hidraw*` for keyboards/mice without curating an ever-changing VID/PID list.
- **Affected component**: [`modules/nixos/hardware/webhid.nix`](../modules/nixos/hardware/webhid.nix).
- **Root cause**: Built-in systemd `70-uaccess.rules` only tags specific security/AV/wallet HID categories with `uaccess`.
- **Implementation**: Package `70-webhid-uaccess.rules` (sorted right after `70-uaccess.rules` and before `71-seat.rules` / `73-seat-late.rules`) applying `TAG+="uaccess"` to `SUBSYSTEM=="hidraw"`, explicitly excluding `ID_SECURITY_TOKEN`, `ID_SMARTCARD_READER`, and `ID_HARDWARE_WALLET` so security-device rules stay authoritative.
- **Trade-off / Risk**: Active-seat user processes receive broader `hidraw` access than per-device VID/PID rules would grant; `0666` world-writable rules and input-device `event*` blanket access are deliberately avoided.
- **Removal condition**: Replace with per-device rules if threat model changes or upstream browser WebHID mediates per-interface descriptors via portal.

## 3. ONLYOFFICE Copied Font Bundle & Private Font Directory

- **Problem**: `onlyoffice-desktopeditors` runs inside an FHS wrapper and skips symlinked Nix store fonts in font discovery.
- **Affected component**: [`modules/home/applications.nix`](../modules/home/applications.nix).
- **Root cause**: Verified upstream `pkgs/by-name/on/onlyoffice-desktopeditors/package.nix` (`onlyoffice-fonts-dir` copies non-symlink font files passed via `extraFontPackages`).
- **Implementation**: Override `onlyoffice-desktopeditors` with `extraFontPackages` containing core multilingual Nix packages (`carlito`, `caladea`, `inter`, `liberation_ttf`, `noto-fonts`, `noto-fonts-cjk-sans`, `noto-fonts-cjk-serif`, `stix-two`). User private Windows fonts placed in `~/.local/share/fonts/private/` are discovered cleanly without polluting Git or public caches.
- **Removal condition**: Remove override if ONLYOFFICE upstream supports symlinked font trees directly.

## 4. Ghostty GNOME Mutter Tuning & Split Keybinds

- **Problem**: GNOME Mutter does not provide background blur, and intercepts `Ctrl+Alt+Arrow` globally for workspace switching.
- **Affected component**: [`modules/home/terminal.nix`](../modules/home/terminal.nix).
- **Implementation**: Set `background-opacity = 0.96` and `background-blur = false` for crisp contrast over arbitrary backgrounds, and bind `ctrl+alt+h/j/k/l=goto_split:{left,down,up,right}` alongside Ghostty defaults.
- **Removal condition**: Re-evaluate opacity/blur only if GNOME Mutter gains native Wayland background blur support.

## 5. Preserving Standard `ls`, VS Code User Config, and Non-FHS Binaries

- **Home Manager `eza`**: `programs.eza` enables `ls`/`ll`/`la` aliases by default; disabled `enableBashIntegration` in [`modules/home/shell.nix`](../modules/home/shell.nix) to preserve standard `ls` semantics.
- **VS Code mutability**: Enabled `mutableExtensionsDir = true` and `mutableUserSettings = true` in [`modules/home/vscode.nix`](../modules/home/vscode.nix) so existing writable `~/.vscode/argv.json` and future manual user tweaks merge cleanly without Nix store read-only lockouts.
- **`nix-ld` minimal shim**: Enabled `programs.nix-ld.enable = true` with nixpkgs' default library list (`LD_LIBRARY_PATH` kept unset) as a pragmatic fallback for unmodified prebuilt Linux executables when native packaging/devShells are not yet justified.
