# Desktop guide

`Super` is the Mod key. `Super+Shift+/` shows every binding; Dux Settings → Keyboard
Shortcuts edits them (saved in `~/.config/niri/dms/binds.kdl`, which overrides the
defaults below).

## Essentials

| Keys | Action |
|---|---|
| `Super+Space` | Application launcher (also files, calculator, commands) |
| `Alt+Space` | Spotlight bar |
| `Super+T`, `Super+Enter`, `Ctrl+Alt+T` | Terminal (Ghostty) |
| `Super+E` | Files (Dux Files) |
| `Super+A` | Control centre: Wi-Fi, Bluetooth, audio, brightness, power profile, VPN |
| `Super+,` | Settings |
| `Super+V` | Clipboard history |
| `Super+Ctrl+N` | Notification centre |
| `Super+X` | Power menu |
| `Super+Alt+L` | Lock |
| `Ctrl+Shift+Esc`, `Ctrl+Alt+Del` | Task manager |
| `Super+O`, `Super+Tab` | Overview |
| `Alt+Tab` | Recent windows |
| `Super+Q` | Close window |
| `Super+F` / `Super+Shift+F` | Maximize column / full screen |
| `Super+W` | Tabbed column |
| `Super+Alt+N` | Night light |
| `Super+Alt+I` | Keep awake (idle inhibit) |
| `Print`, `Ctrl+Print`, `Alt+Print`, `Super+Shift+S` | Screenshot region / screen / window / region (copied and saved to `~/Pictures/Screenshots`) |

niri arranges windows in columns on an endless horizontal strip per workspace: `Super+←/→`
moves focus between columns, `Super+↑/↓` between windows and workspaces;
add `Ctrl` to move the window instead.

## Online meetings

- **Sharing the screen or a window** (Brave, Firefox, Zoom, Teams/Meet in the browser):
  the app opens the system picker; choose a monitor or a window. Notifications are hidden
  from all screencasts.
- **Switching what you share without stopping:** choose *niri Dynamic Cast Target* in the
  picker, then `Super+Alt+C` shares the focused window, `Super+Alt+Shift+C` the focused
  monitor and `Super+Alt+X` pauses.
- **Presenting a window full screen while you keep other windows:** `Super+Ctrl+Shift+F`
  (windowed full screen: the app believes it is full screen and the share shows only its
  content).
- **Zoom:** first run, set Settings → Share Screen → Advanced → *Screen capture mode on
  Wayland* to **PipeWire Mode** (`enableWaylandShare` is already seeded).
- Camera: Snapshot tests the webcam; browser and Zoom access it directly (PipeWire camera
  portal for apps that use it). Audio devices switch in the control centre, per-app routing
  in Volume Control (pavucontrol).
- The screen stays on during calls and videos (apps inhibit idle through the shell).

## Displays and presentations

`Super+P` picks **Mirror**, **Extend**, **External display only** or **Laptop panel only**.
Details, limits and troubleshooting: [presentation.md](presentation.md). Persistent
arrangements (position, scale, refresh rate, per-setup profiles) are in Dux Settings →
Displays; `Super+Ctrl+P` cycles saved profiles.

## Vietnamese input (Fcitx5 + Lotus)

- `Ctrl+Space` toggles between English (keyboard-us) and Lotus. The Dux bar shows the
  active input method; the OSD confirms changes.
- Lotus settings (Telex/VNI, spelling check, macros): `fcitx5-lotus-settings`, or the Fcitx
  configuration tool `fcitx5-configtool` for global options and hotkeys.
- Works in GTK and Qt apps, Brave, Firefox, VS Code (Electron), Ghostty, X11 apps,
  Zoom, and ONLYOFFICE (started through its IBus compatibility path).

## Files, defaults and documents

| Type | Opens with |
|---|---|
| Web links, HTML | Brave Origin |
| Folders, archives (zip, tar.*, 7z, rar) | Dux Files: archives browse like folders; extract or compress from the context menu |
| Images | Image Viewer (Loupe) |
| PDF, DjVu, comics | Papers |
| Office documents, CSV | ONLYOFFICE |
| Text, Markdown, JSON | Text Editor |
| Video / audio | mpv / Decibels |

Change a default from an app ("Set as default") or Dux Files → Open With; the choice goes to
`~/.config/mimeapps.list` and overrides the system default.

## Devices

- **Bluetooth:** control centre. Headset battery levels are shown in the shell.
- **Printers:** network printers (IPP Everywhere / AirPrint) and USB IPP printers appear
  automatically; add or configure in Dux Settings → Printers. Older printers that need a
  PPD: *Print Settings* (system-config-printer). CUPS web UI: <http://localhost:631>.
- **Scanners:** *Document Scanner*. Network and USB eSCL/WSD scanners are found
  automatically (sane-airscan).
- **External drives and phones:** mounted from Dux Files' sidebar (udisks2, gvfs MTP).
- **Thunderbolt docks:** authorize once when prompted; `boltctl list` shows devices.
- **External monitor brightness:** the brightness slider drives monitors over DDC/CI.
- **Firmware:** `fwupdmgr get-updates` (Dell BIOS, dock and Thunderbolt firmware via LVFS).

## Power and security

- Power profiles (Power Saver / Balanced / Performance) in the control centre drive the Dell
  platform profile and the CPU's energy preference.
- Battery charge limit: Dux Settings → Battery (protects the battery when mostly on AC).
- Idle policy (Dux Settings → Power & Sleep): on AC the screen turns off after 10 min and locks
  after 15 min, never suspends; on battery it turns off and locks after 5 min and suspends
  after 15 min. Closing the lid suspends (locks first) unless an external display is
  connected.
- Fingerprint: `sudo`, administrator prompts (polkit) and the lock screen accept a finger
  or the password. The greeter asks for the password, because it also unlocks the keyring.
- Passwords and keys: *Passwords and Keys* (Seahorse).
- Windows: F12 at power-on, or add "Windows Boot Manager" under Dux Settings → Power & Sleep
  → Reboot targets; the power menu then offers "Reboot to Windows Boot Manager" (one-time
  EFI BootNext, admin prompt), and the following boot returns to NixOS.

## Containers and development

- `podman` is rootless; Podman Desktop uses the user's Podman socket.
- `docker` starts on first use (socket activation). Membership in the `docker` group is
  equivalent to root; prefer Podman for untrusted images.
- `nix develop` in this repository provides the Nix tooling; `direnv` loads it automatically
  after `direnv allow`.
- VS Code keeps extensions you install yourself; Nix tooling (nixd, nixfmt) is preconfigured.
