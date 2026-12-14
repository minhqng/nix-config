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
  the app opens the system picker; choose a monitor or a window. Dux turns Do Not Disturb
  on while anything is shared, and notification popups are blanked in screencasts
  (critical ones still show on the laptop).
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

## Input methods: German (US) and Vietnamese (Fcitx5)

The system language is English throughout (messages, menus; dates, units and paper from
`en_GB`: 24-hour clock, day-month dates, metric, A4). Typing has two input methods:

- **German (US)**, the default: the US keyboard layout key for key, with **Right Alt**
  (AltGr) for German characters. Left Alt is never affected.

  | Right Alt + | types | with Shift |
  |---|---|---|
  | `a` / `'` | ä | Ä |
  | `o` / `;` | ö | Ö |
  | `u` / `[` | ü | Ü |
  | `s` / `-` | ß | ẞ |
  | `e` | € | |
  | `3` | § | ° |
  | `c` | Compose: then `,` `"` → „ · `<` `"` → “ · `-` `-` `.` → – · `.` `.` → … · `"` `a` → ä | |

  (Layout `de(us)` from xkeyboard-config, applied by Fcitx5 only while German is active.)
- **Vietnamese (Lotus)**: Telex/VNI. Right Alt is an ordinary Alt key here.
- `Ctrl+Space` toggles between them. The Dux bar shows the active input method; the OSD
  confirms changes. The list is declared in `modules/nixos/desktop/input-method.nix` and
  re-applied on every rebuild (changes made in `fcitx5-configtool` do not persist).
- Lotus settings (Telex/VNI, spelling check, macros): `fcitx5-lotus-settings`, or the Fcitx
  configuration tool `fcitx5-configtool` for global options and hotkeys.
- Works in GTK and Qt apps, Brave, Firefox, VS Code (Electron), Ghostty, X11 apps,
  Zoom, and ONLYOFFICE (started through its IBus compatibility path).

## Appearance: Mineral Jade

One palette (`modules/theme/mineral-jade.nix`) themes everything: graphite surfaces, jade
for focus and primary actions, silver sage, a little champagne, and semantic colours only
for meaning. Dark is the default; light mode (porcelain) follows the Dux light/dark toggle.

- **Shell and windows:** the Dux bar, pop-outs and notifications are 76% opaque, Dux's
  own windows 80% and cards inside them 84%, over niri's frosted-glass blur. Windows have 12 px corners, 8 px gaps
  and a 2 px jade focus ring; motion is short and critically damped (no bounce).
- **Wallpaper at sign-in:** Dux Shell draws the wallpaper once its interface has loaded,
  about two seconds after niri starts. Until then `wallpaper-preload` shows the same
  wallpaper (and fill mode) with swaybg, read from Dux's own session state, and stops when
  Dux's wallpaper is on every output; niri's backdrop is black for the instant before.
- **Apps:** Dux renders the palette into GTK 3/4 (`dank-colors.css`), Qt (qt5ct/qt6ct),
  Fcitx5's candidate window and niri's colours. Ghostty and VS Code carry hand-made
  Mineral Jade themes, dark and light.
- **What is enforced:** the theme keys in Dux's `settings.json` (theme, transparency,
  blur, corners, gaps, motion, fonts) are restored on every rebuild; change them in the
  repository. Everything else in Dux Settings stays yours; the choices made there so far
  (bar, clock, lock screen, launcher, notepad, weather, cursor, touchpad) are recorded in
  `modules/home/desktop/dux-preferences.json` and seeded on a fresh install.
- **Contrast:** `nix build .#checks.x86_64-linux.theme` checks every text colour against
  WCAG (AA for text, AAA for body text).

## Terminal

Ghostty: JetBrainsMono Nerd Font Mono 11 pt, 80% opaque with blur, a thin bar cursor with
a short jade trail when it jumps (`modules/home/apps/ghostty/cursor-trail.glsl`; it runs
only while the window is focused). Programs that ask for another cursor shape (Vim's
normal mode) still get it. The prompt is Starship's *catppuccin-powerline* layout in Mineral
Jade. `fastfetch` shows the NixOS logomark carved as a faceted jade stone with a
champagne inlay, centred beside its four sections (System, Desktop, Hardware,
Connectivity) and a little shorter than them. The sections hang off one thin rail (`├── System`) that ends in the colour
swatches, with no boxes; narrow windows put the logo above the text, terminals without
graphics get the built-in text logo.

`dgop top` is a terminal system monitor (Dux GOP, the library behind the bar's CPU and
memory widgets and the task manager); `dgop cpu`, `dgop memory`, `dgop processes` and the
others print one reading, `--json` for scripts. Dux renders its colours from the theme.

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
- Battery charge mode: Dux Settings → Battery. The Dell firmware offers Trickle, Fast,
  Standard, Adaptive (current) and Custom (`/sys/class/power_supply/BAT0/charge_types`).
- Idle policy (Dux Settings → Power & Sleep): on AC the screen turns off after 10 min, locks
  after 15 min and suspends after 20 min; on battery it turns off and locks after 5 min and suspends
  after 15 min. Closing the lid suspends (locks first) unless an external display is
  connected.
- Fingerprint: `sudo`, administrator prompts (polkit) and the lock screen accept a finger
  or the password. The greeter asks for the password, because it also unlocks the keyring.
- Passwords and keys: *Passwords and Keys* (Seahorse).
- Windows: F12 at power-on, or the power menu's "Reboot to Windows Boot Manager" (one-time
  EFI BootNext, admin prompt; the following boot returns to NixOS). The entry is preset;
  manage reboot targets under Dux Settings → Power & Sleep → Reboot targets.

## Containers and development

- `podman` is rootless; Podman Desktop uses the user's Podman socket.
- `docker` starts on first use (socket activation). Membership in the `docker` group is
  equivalent to root; prefer Podman for untrusted images.
- `nix develop` in this repository provides the Nix tooling; `direnv` loads it automatically
  after `direnv allow`.
- VS Code keeps extensions you install yourself; Nix tooling (nixd, nixfmt) is preconfigured.
