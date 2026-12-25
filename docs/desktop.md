# Desktop guide

`Super` is the Mod key. `Super+Shift+/` shows every binding. Dux Settings → Keyboard
Shortcuts can change what a key does or add keys (saved in `~/.config/niri/dms/binds.kdl`,
which overrides the defaults below). It cannot remove a key bound in
`modules/home/desktop/niri.kdl`, so giving an action another key there leaves the old key
working too.

## Windows

Apps open filling the screen. Dialogs, small tools (calculator, volume, clocks, audio
player) and the windows of browser extensions (a password manager's unlock window) float in
the middle at their own size. The arrow keys place windows as on Windows and GNOME:

| Keys | Action |
|---|---|
| `Super+←` / `Super+→` | Left / right half, with the app used last in the other half. Again: ⅔, then ⅓ of the width. The other side: swap |
| `Super+↑` | Fill the screen |
| `Super+↓` | A smaller, floating window in the middle; again: hide it |
| `Super+F` | Fill the screen, or back to what it was: its half, or the smaller window |
| `Super+H` | Hide: the app used before it comes back |
| `Super+Z` | All windows of the workspace side by side; again: each fills the screen |
| `Super+Q`, `Alt+F4` | Close |
| `Super+Shift+F` | Full screen |
| `Super+Ctrl+Shift+F` | Windowed full screen (for sharing one window) |

- **Two halves belong together.** Going back to either brings both back, and when one closes,
  floats or is dragged away, the other fills the screen. Dragged to the other side, the two
  have swapped. An app that is alone takes its half, and the next app opened there gets the
  other half.
- **A dialog or small tool** (whatever opens floating) keeps its size: the four arrow keys move
  it left, right, up and down over nine places on the screen. `Super+F` still fills the screen
  with it. Zoom's main window opens like this too, because its sign-in page has a fixed size;
  a meeting fills the screen.
- **A hidden window** keeps its icon on the bar: click it, or use `Alt+Tab`. If nothing else
  is on the workspace, hiding shows an empty one. A dialog or small tool goes to the
  scratchpad (below).
- **With the mouse:** drag with `Super` held to move any window, also one without a title bar;
  drag with the right button to resize it. A right click while dragging switches it between
  floating and tiled.
- A smaller window stays above the ones that fill the screen, also when they have the focus:
  niri always draws floating windows on top. Fill or hide it when it is in the way.
- Sign-in windows that a web page opens ("Sign in with Google") fill the screen: to niri they
  look like any other browser window. They close by themselves afterwards.

Less often needed:

| Keys | Action |
|---|---|
| `Super+R` / `Super+Shift+R` | Next preset width / height (⅓, ½, ⅔, full) |
| `Super+-` / `Super+=` | 10% narrower / wider; with `Shift`, lower / taller |
| `Super+[` / `Super+]` | Stack the window onto the column on the left / right, or take it out |
| `Super+W` | Show a stack as tabs |
| `Super+C` | Centre the column |
| `Super+Ctrl+F` | Widen the column into the free space |
| `Super+Shift+T` | Float or tile the window (`Super+Shift+V` switches between floating and tiled) |
| `Super+S` | Show or hide the scratchpad, a hidden workspace for parked windows |
| `Super+Alt+S` | Park the window in the scratchpad (Dux uses `Super+Shift+S`, the capture key here) |
| `Super+Ctrl+S` | Bring the scratchpad's window back to the current workspace |

## Moving around

niri lays windows out side by side on an endless horizontal strip, one strip per workspace;
each monitor stacks its workspaces vertically. So the next window is to the right, and the
next workspace below.

| Keys | Action |
|---|---|
| `Alt+Tab`, `` Alt+` `` | Recent windows, on every monitor; recent windows of the same app |
| `Super+O`, `Super+Tab` | Overview: every workspace, zoomed out |
| `Super+Ctrl+←` / `Super+Ctrl+→` | Next window to the left / right |
| `Super+Ctrl+↑` / `Super+Ctrl+↓` | Workspace above / below (in a stack, first the window above / below) |
| `Super+Ctrl+Shift+←` … `Super+Ctrl+Shift+↓` | The same, taking the window along |
| `Super+Shift+←` … `Super+Shift+↓` | Send the window to the monitor in that direction |
| `Super+Alt+←` … `Super+Alt+↓` | Go to the monitor in that direction |
| `Super+Home` / `Super+End` | First / last window; with `Shift`, move the window there |
| `Super+PgUp` / `Super+PgDn`, `Super+I` / `Super+U` | Workspace above / below; with `Shift`, take the window along |
| `Super+Ctrl+PgUp` / `Super+Ctrl+PgDn`, `Super+Ctrl+I` / `Super+Ctrl+U` | Move the workspace itself up / down |
| `Super+1` … `Super+9` | Workspace 1-9; with `Shift`, take the window along |
| `Super+Backspace` | Back to the previous workspace |

With the mouse: `Super`+wheel scrolls through workspaces, `Super+Shift`+wheel through windows.

## Touchpad

| Fingers | Gesture | Action |
|---|---|---|
| 1 | tap or press | Click |
| 2 | tap; or press the lower right corner with one | Right click |
| 3 | tap | Middle click: paste the selection, open a link in a new tab |
| 1 | tap, then touch and drag | Drag: move a window by its title bar, select text |
| 2 | scroll; pinch | Scroll; zoom (web pages, pictures, documents) |
| 2 | swipe left / right in Brave and Firefox | Forward / back |
| 2 | scroll with `Super` held | Workspaces (up, down), windows (left, right) |
| 3 | swipe left / right | Next window; the view follows the fingers |
| 3 | swipe up / down | Next workspace |
| 4 | swipe up / down | Open / close the overview |
| 4 | swipe left / right | Snap the window to that half, like `Super+←` and `Super+→` |
| 4 | tap | Notification centre |

Speed, scrolling direction and tapping: Dux Settings → Mouse & Touchpad. With its click
method on *Default*, the lower right corner is the right button, as on Windows; with
*Clickfinger* it is a left click there too, and two fingers pressing make the right click.
While the built-in keyboard is typed on, the pad ignores everything but four fingers. A thumb
that rests on it does not count as one of them.

## Shell, apps and session

| Keys | Action |
|---|---|
| `Super+Space` | Application launcher (also files, settings, clipboard, commands; it does not calculate) |
| `Alt+Space` | Spotlight bar |
| `Super+B` | Web browser: the default one (Brave Origin) |
| `Super+T`, `Super+Enter`, `Ctrl+Alt+T` | Terminal (Ghostty) |
| `Super+E` | Files (Dux Files) |
| `Super+A` | Control centre: Wi-Fi, Bluetooth, audio, brightness, power profile, VPN |
| `Super+,` | Settings |
| `Super+V` | Clipboard history |
| `Super+.` | Emoji and symbols: type a name in English or Vietnamese (*heart*, *trai tim*, *arrow*), and it goes into the window in use |
| `Super+Ctrl+N` | Notification centre |
| `Super+N` | Notepad |
| `Super+X` | Power menu |
| `Super+L`, `Super+Alt+L` | Lock |
| `Ctrl+Shift+Esc`, `Ctrl+Alt+Del` | Task manager |
| `Super+Shift+S`, `Print` | Capture: screenshot, text, colour, recording (see Capture) |
| `Ctrl+Print`, `Alt+Print` | Screenshot of the screen / the window at once |
| `Super+Shift+C` | Colour picker and palettes |
| `Super+Escape` | Take the shortcuts back from an app that captured them (remote desktop, VM) |

Volume, microphone, media and brightness keys also work on the lock screen; with `Ctrl`,
the volume keys change the playing app's volume instead. Tapping `Super` alone does nothing:
niri 26.04 cannot bind it (its next release can).

## Modes and states: `Super+Alt`

| Keys | Action |
|---|---|
| `Super+Alt+D` | Do Not Disturb |
| `Super+Alt+N` | Night light |
| `Super+Alt+I` | Keep awake (idle inhibit) |
| `Super+Alt+T` | Light / dark theme |
| `Super+Alt+P` | Next power profile (Power Saver, Balanced, Performance) |
| `Super+Alt+A` | Next audio output (speakers, HDMI, a headset) |
| `Super+Alt+W`, `Super+Alt+M`, `Super+Alt+C` | Share the focused window / monitor, clear (see Online meetings) |
| `Super+Alt+V` | Start or stop a screen recording (see Capture) |
| `Super+Alt+E` | Draw on the live screen, also while sharing it: pen, text, undo; again to put it away |
| `Super+Alt+R` | Rename the workspace |
| `Super+Alt+F` | The showcase: terminals of every shape on the wallpaper (see Terminal toys) |

Each toggle shows its new state. Do Not Disturb appears as an icon on the bar's
control-centre button. The power profile, audio output and keep-awake changes appear on
screen.

## Online meetings

- **Sharing the screen or a window** (Brave, Firefox, Zoom, Teams/Meet in the browser):
  the app opens the system picker; choose a monitor or a window. Dux turns Do Not Disturb
  on while anything is shared, and notification popups are blanked in screencasts
  (critical ones still show on the laptop).
- **Switching what you share without stopping:** choose *niri Dynamic Cast Target* in the
  picker, then `Super+Alt+W` shares the focused window and `Super+Alt+M` the focused
  monitor; `Super+Alt+C` clears it (the stream shows nothing until you pick again).
- **The window being shared** (picked as a window, not the whole monitor) has a champagne ring
  instead of a jade one, for as long as it is shown.
- **Drawing while you present:** `Super+Alt+E`. The others see it too when you share the
  monitor.
- **Presenting a window full screen while you keep other windows:** `Super+Ctrl+Shift+F`
  (windowed full screen: the app believes it is full screen and the share shows only its
  content).
- **Zoom:** first run, set Settings → Share Screen → Advanced → *Screen capture mode on
  Wayland* to **PipeWire Mode** (`enableWaylandShare` is already seeded).
- Camera: Snapshot tests the webcam; browser and Zoom access it directly (PipeWire camera
  portal for apps that use it). Audio devices switch in the control centre, per-app routing
  in Volume Control (pavucontrol).
- The screen stays on during calls and videos (apps inhibit idle through the shell).

## Capture: screenshots, text, recording

`Super+Shift+S` (or `Print`) freezes the screen, as on Windows: drag an area, or click a
window, and the picture is copied and saved to `~/Pictures/Screenshots`. The toolbar above
offers the rest; `Esc` closes it.

| Button | What it does |
|---|---|
| Screen | The whole monitor |
| Draw | Select an area and draw on it: arrows, boxes, text, blur; `Enter` saves and copies |
| Scroll | One long picture of a page: select it, scroll, press `Enter` |
| Text | Copy the text in an area (English, Vietnamese, German), or what a QR code says |
| Colour | Copy the colour of a pixel |
| Record: Area, Screen | Record an area or the monitor, without a dialog |
| Record: Window | Record one window, also when it moves or something covers it: pick it in the system dialog |

- **Stop** a recording with the same key (the toolbar then has a *Stop* button) or with
  `Super+Alt+V`. It is saved to `~/Videos/Screencasts`; the notification has *Open* and *Open
  Folder*.
- `Super+Alt+V` alone starts a recording through the system dialog and stops it. Tick
  *Remember* there to skip the dialog next time; *Window* in the toolbar asks again. With
  *niri Dynamic Cast Target* as the source, `Super+Alt+W` / `Super+Alt+M` switch what is
  recorded while it runs.
- Every recording counts as a screen share: the bar shows the indicator and Do Not Disturb is
  on. Through the system dialog (*Window*, `Super+Alt+V`), the clipboard history,
  notifications and every pop-out opened from the bar are blanked as well; an *Area* or
  *Screen* recording shows them if you open them. Password prompts and the windows of password
  managers (Bitwarden) are black in both, and in screenshots.
- Sound: the speakers' output and the microphone in one track. The microphone keeps its
  mute state (`XF86AudioMicMute`).
- H.264 + AAC in MP4, encoded on the GPU, up to 60 frames a second. Cancelling saves nothing;
  a recording that fails shows a notification. One that is cut off by signing out, a crash or an
  empty battery still plays, but for its last seconds (after an empty battery, half a minute).

## Displays and presentations

`Super+P` (or the keyboard's display-switch key) picks **Mirror**, **Extend**, **External
display only** or **Laptop panel only**.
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
  re-applied on every rebuild (changes to the list made in Dux Settings do not persist).
- Lotus settings (Telex/VNI, spelling check, macros): `fcitx5-lotus-settings`. Global
  options, hotkeys and addons: Dux Settings → Input method. The separate Fcitx5
  configuration tool is not installed, so the tray menu's *Configure* does nothing; the
  few options Dux names as not shown are set in `modules/nixos/desktop/input-method.nix`.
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
- **What is enforced:** the theme keys in Dux's `settings.json` (theme, icons,
  transparency, blur, corners, gaps, motion, fonts) are restored on every rebuild; change
  them in the repository. Everything else in Dux Settings stays yours, except *render control*,
  which stays off until niri's next release ([architecture.md](architecture.md)). The choices made
  there are copied into `modules/home/desktop/dux-preferences.json` from time to time and seeded
  on a fresh install.
- **Contrast:** `nix build .#checks.x86_64-linux.theme` checks every text colour against
  WCAG (AA for text, AAA for body text).

## Terminal

Ghostty: JetBrainsMono Nerd Font Mono 11 pt, 80% opaque with blur, a thin bar cursor with a short
jade trail when it jumps (`modules/home/apps/ghostty/cursor-trail.glsl`). The trail takes a
third of the GPU, so it is drawn only for 0.2 s after a move of the cursor (a patch,
`pkgs/ghostty`), and not at all on battery. Programs that ask for another cursor shape (an
editor's normal mode) still get it. The prompt is Starship's *catppuccin-powerline* layout
in Mineral Jade. `fastfetch` shows the NixOS logomark carved as a faceted jade stone with a
champagne inlay, centred beside its four sections (System, Desktop, Hardware, Connectivity) and a
little shorter than them. The sections hang off one thin rail (`├── System`) that ends in the colour
swatches, with no boxes; narrow windows put the logo above the text, terminals without graphics get
the built-in text logo.

- `Tab` completes without regard to capitals and shows the choices; again, it goes through them.
  `↑` finds earlier commands that begin like the one being typed, `Ctrl+R` searches them all.
  A command is kept as soon as it runs, so a new window knows it. `Ctrl+Backspace` deletes a word.
- A command that ran for more than half a minute reports its end when you are elsewhere, and a
  window in which something still runs asks before it closes.
- `bat`, `git diff`, `fzf`, `tmux`, `man` and the rest use the terminal's own colours,
  so they follow light and dark. `tldr tar` shows short examples for a command.

`dgop top` is a terminal system monitor (Dux GOP, the library behind the bar's CPU and
memory widgets and the task manager); `dgop cpu`, `dgop memory`, `dgop processes` and the
others print one reading, `--json` for scripts. Dux renders its colours from the theme.

## Terminal toys

`showcase` (`Super+Alt+F`, or the launcher) opens terminals of every shape on the wallpaper: a
capsule of falling characters, `fastfetch`, Dux's system monitor, a tree that fills a leaf, an
aquarium in a bowl, and a sea in a flat capsule, which music raises. On an ultrawide monitor there
are two more. They fly out from the middle, take their shapes, and start together; the same key
or command ends it.

- The windows stand on the left and below, so that a wallpaper's subject on the right stays free.
  `showcase --mirror` turns it round for one with its subject on the left.
- Everything takes the colours of the terminal, in light and dark mode, and one gradient from jade
  to champagne runs on through all the frames.
- After a change of monitor or scale, end it and open it again: the windows keep their old places.
- `showcase shot` opens it, waits for the tree to grow and saves a screenshot. The user and host
  name and the running programs are in it, but no address.

Each program is also a command of its own:

| Command | What it does |
|---|---|
| `fastfetch`, `ff` | The system beside its logo |
| `dgop top` | Processor, memory, disks, network and processes |
| `matrix` | Falling characters |
| `pipes` | Pipes that grow through the window |
| `aquarium` | Fish, a ship, and what lives in the deep |
| `bonsai` | A tree that grows |
| `moon` | Tonight's moon, with the lunar calendar in Vietnamese |
| `cava` | What is playing, as a spectrum |

## Files, defaults and documents

| Type | Opens with |
|---|---|
| Web links, HTML | Brave Origin |
| Folders, archives (zip, tar.*, 7z, rar) | Dux Files: archives browse like folders; extract or compress from the context menu |
| Images | Image Viewer (Loupe) |
| PDF, DjVu, comics | Papers |
| Office documents, CSV | ONLYOFFICE |
| Text, Markdown, JSON, source code, LaTeX | Dux Edit (spelling: British English, German) |
| Jupyter notebooks | VS Code |
| Mail addresses (`mailto:`) | *Mail*: a new message in Gmail, in the browser |
| Video / audio | mpv / Decibels |
| Fonts | Font Viewer |
| Disk images (ISO, IMG) | GNOME Disks, which opens them as a drive |

**Selecting files:** tick the boxes at the left of the list, or the one in its header for all;
in the grid they appear on the item under the pointer. `Ctrl` and `Shift` with a click, and
dragging a frame, work too. The boxes can be switched off in Dux Files' Settings → Files →
Selection checkboxes.

**New files:** *New document* in the context menu offers blank Word, Excel and PowerPoint files, and
whatever else you put into `~/Templates`.

**A file as it was before:** *Previous Versions* in the launcher opens the hourly snapshots of your
files, back to four weeks. Open one, then `minhqng`, and copy the file back.

**Pictures and PDF:** *Switcheroo* converts pictures (a phone's HEIC to JPEG), *PDF Arranger*
joins, splits and reorders pages. In the terminal: `ffmpeg`, `pdfunite`.

What you copy stays available when the app it came from is closed.

Change a default from an app ("Set as default") or Dux Files → Open With; the choice goes to
`~/.config/mimeapps.list` and overrides the system default.

## Devices

- **Bluetooth:** control centre. Headset battery levels are shown in the shell.
- **Printers:** network printers (IPP Everywhere / AirPrint) and USB IPP printers appear
  automatically; add or configure in Dux Settings → Printers. Older printers that need a
  PPD: *Print Settings* (system-config-printer). CUPS web UI: <http://localhost:631>.
- **Scanners:** *Document Scanner*. Network and USB eSCL/WSD scanners are found
  automatically (sane-airscan).
- **External drives and phones:** a USB stick, disk or memory card shows a notification with
  an *Open* button; all of them, and phones, are in Dux Files' sidebar (udisks2, gvfs MTP).
  Nothing is mounted before you open it. Eject it in the sidebar before unplugging.
- **Files to and from a phone without a cable:** *LocalSend*, with the app of the same name on the
  phone (iPhone, Android) or on another computer in the same network.
- **Wi-Fi with a sign-in page** (hotel, campus): *Log in to network* appears under Wi-Fi in the
  control centre. For eduroam, Dux Settings → Wi-Fi imports the university's `.eap-config` file.
- **Keyboards and mice with a web configurator** (VIA, Vial): open it in Brave. The interface that
  keystrokes come from stays closed to programs, so a keyboard that mixes the two in one cannot
  be configured this way.
- **Thunderbolt docks:** authorize once when prompted; `boltctl list` shows devices.
- **External monitor brightness:** the brightness slider drives monitors over DDC/CI.
- **Firmware:** `fwupdmgr get-updates` (UEFI certificate and dbx updates, dock and
  Thunderbolt firmware, via LVFS). LVFS has no BIOS for this model: put the installer (.exe) from
  Dell's support site on the EFI partition (`/boot`) or a FAT32 stick, start it with F12 → BIOS
  Flash Update, and delete it from `/boot` afterwards. (Or run it in Windows.)

## Power and security

- Power profiles (Power Saver / Balanced / Performance) in the control centre drive the Dell
  platform profile and the CPU's energy preference. With all cores busy on mains, Balanced draws 56 W
  for a minute and a half and then 45 W; Performance 70 W for twenty seconds and then 50 W, hotter and
  louder. By the clocks that both reached, Performance is ahead only after three minutes, and by 4%
  after ten.
- Battery charge mode: the Dell firmware offers Trickle, Fast, Standard, Adaptive (current)
  and Custom, in BIOS setup or as root through
  `/sys/class/power_supply/BAT0/charge_types` (for example
  `echo Standard | sudo tee /sys/class/power_supply/BAT0/charge_types`). Dux Settings →
  Battery → Charge limit writes charge-threshold files instead; on this BIOS they answer "No such
  device", so use the charge modes.
- Idle policy (Dux Settings → Power & Sleep): on mains power the session locks after 10 min without
  input, the screen goes off 15 s later, and the laptop suspends 20 min after the lock. On battery the
  session locks and the screen goes off after 5 min, and the laptop suspends 15 min after the lock.
  Closing the lid locks and suspends, unless an external display is connected.
- Keep Awake (`Super+Alt+I`, or the control centre, there also for 15 minutes to 8 hours) keeps the
  screen on and the session from locking and suspending by itself until you switch it off again, also
  across a restart. Closing the lid still locks and suspends. With its option *Stay awake with the lid
  closed*, closing the lid only locks the session: the laptop goes on running, in a bag too.
- Low battery: a notification at 20% and a critical one at 10%.
- Fingerprint: `sudo`, administrator prompts (polkit) and the lock screen accept a finger
  or the password. `sudo` waits ten seconds for a finger, then asks for the password. The
  greeter asks for the password, because it also unlocks the keyring.
- Passwords and keys: *Passwords and Keys* (Seahorse).
- Windows: F12 at power-on, or the power menu's "Reboot to Windows Boot Manager" (one-time
  EFI BootNext, admin prompt; the following boot returns to NixOS). The entry is preset;
  manage reboot targets under Dux Settings → Power & Sleep → Reboot targets. Windows keeps the
  hardware clock in local time, so NixOS starts seven hours ahead after it, until the network corrects
  the clock. This ends that; type it once in Windows, in a terminal opened as administrator
  (`reg delete` with the same key and `/v RealTimeIsUniversal /f` takes it back):

  ```
  reg add HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
  ```

## Containers and development

- `podman` is rootless; Podman Desktop uses the user's Podman socket.
- `docker` starts on first use (socket activation), and with it the containers that ask to be
  restarted. Nothing cleans up by itself: `docker system prune`. Membership in the `docker` group is
  equivalent to root; prefer Podman for untrusted images.
- `nix develop` in this repository provides the Nix tooling; `direnv` loads it automatically
  after `direnv allow`.
- VS Code keeps extensions you install yourself; Nix tooling (nixd, nixfmt) is preconfigured.
