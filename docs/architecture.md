# Architecture

## Principles

1. **One source of truth.** Everything that defines the machine is in this repository and
   pinned by `flake.lock`. Nothing is configured by hand that NixOS can express.
2. **One owner per concern.** Each session service has exactly one provider. Overlapping
   daemons (two notification servers, two polkit agents, a tray applet next to the shell's
   network panel) cause duplicate prompts and races, so they are excluded and tested for
   (`tests/policy.nix`).
3. **Immutable configuration, mutable preferences.** System policy is read-only. Things a
   user changes from a GUI (shell settings, editor settings, Zoom settings) are *seeded*
   once and then belong to the user, except for a few *managed* keys (the look) that every
   activation merges back.
4. **Data, configuration and credentials are separate.** Configuration is in Git. User data
   is in `/home` (snapshotted, backed up). Credentials are imperative state that never
   enters Git or the Nix store (password hashes, Wi-Fi keys, restic passwords).
5. **Verified, not assumed.** Options and packages are checked against the pinned nixpkgs
   and Home Manager sources, and behaviour by the checks in `tests/`.

## Layers

```
flake.nix ── nixosConfigurations.inspiron-7620
  hosts/inspiron-7620/         machine facts only
    hardware-configuration.nix   generated (nixos-generate-config); UUIDs, kernel modules
    storage.nix                  btrfs mount options, scrub, btrbk snapshots of /home
    speakers.nix                 quirk alias for the top speakers
    default.nix                  hostname, user identity, this processor's microcode, stateVersion
  modules/nixos/               reusable system policy
    core/       boot, nix, nixpkgs (overlay, unfree allowlist), Home Manager wiring,
                locale, users, security, admin tools
    hardware/   firmware, graphics (VA-API), audio, power, fingerprint, peripherals
    desktop/    niri, Dux, greeter, portals, theming, fonts, input method, apps, MIME
    services/   networking, printing and scanning, containers, memory, backup
  modules/theme/mineral-jade.nix  the palette (plain data): every themed component reads it
  modules/home/                per-user configuration (Home Manager, same generation)
    desktop/    validated niri config, Dux settings and theme, input-method profile sync,
                XDG dirs, session variables and helper services
    apps/       browser, terminal (Ghostty + cursor shader), VS Code (+ theme), office
    shell/      bash, Starship, fastfetch, git, development tools
  pkgs/                        local packages (overlay → pkgs.workstation.*)
  tests/                       flake checks
```

Home Manager runs as a NixOS module: one build, one generation and one rollback cover
both system and user configuration.

## Service ownership

| Concern | Owner | Notes |
|---|---|---|
| Login | greetd + Dux Greeter (niri, locked down) | Greeter mirrors the user's theme (`configHome`) |
| Compositor, outputs, input devices | niri (`niri.service`, systemd session) | Output layout edited in Dux Settings → `dms/outputs.kdl` |
| Window placement | `window-snap` (niri IPC) | One run per key; `window-snap.service` keeps the halves of a split together |
| Touchpad gestures | niri; `touchpad-gestures.service` for four fingers to the side and the four-finger tap | Reads the touchpad only (udev `uaccess`), no `input` group |
| Bar, launcher, OSD, control centre | Dux Shell (`dms.service`) | |
| Notifications (`org.freedesktop.Notifications`) | Dux Shell | Do Not Disturb while sharing (Dux) and while mirroring (`display-mode`); popups and the notification centre blanked in screencasts |
| Clipboard history | Dux Shell (`Super+V`) | fcitx5's clipboard addon is disabled |
| What was copied, once its app has closed | `wl-clip-persist.service` | Dux records it but does not offer it again |
| Polkit agent | Dux Shell | Fingerprint offered first (`polkit-1`) |
| Network secrets, Wi-Fi/VPN/802.1X UI | Dux Shell + NetworkManager | Dux Settings edits Ethernet, Wi-Fi (802.1X too), WireGuard and imported VPNs, addresses, DNS and routes; `nm-connection-editor` for VPN plugin options, proxies and bond/bridge/VLAN; no `nm-applet` |
| Lock screen, idle, DPMS, suspend policy | Dux Shell (logind integration) | `/etc/pam.d/dankshell`, fingerprint in parallel |
| Screen inhibit (`org.freedesktop.ScreenSaver`) | Dux Shell | Video calls and players keep the screen on |
| Power profiles | power-profiles-daemon | Dell `platform_profile` + Intel EPP; no TLP |
| CPU power limit (PL1) | thermald, adaptive mode | Applies Dell's DPTF tables; follows the power profile |
| Battery state, charge mode | UPower; the Dell firmware's charge modes (`charge_types`, root) | Dux's charge limit writes threshold files, which this firmware does not support (docs/desktop.md) |
| Files, `org.freedesktop.FileManager1`, archives | Dux Files (`dfiles.service`) | Patched: selection checkboxes |
| Removable drives | Dux Files mounts them (udisks2) | `removable-drives.service` only announces them; nothing is mounted before the user opens one |
| File chooser portal | Dux Files (`dfiles`), GTK fallback | Dialogs have their own app id (`dev.duxlabs.files.chooser`) and float |
| Screencast, screenshot, remote-desktop portals | xdg-desktop-portal-gnome (niri module default) | Uses niri's Mutter-compatible D-Bus API |
| Secrets | GNOME Keyring (unlocked by the login password) | Seahorse to manage |
| Input method | Fcitx5 + Lotus (XDG autostart) | input-method-v2 / text-input-v3; XIM for X11. Options in Dux Settings (no `fcitx5-configtool`); the few it does not show are declared |
| Firewall | NixOS (`networking.firewall`) | Dux Settings' firewall page drives firewalld or ufw, neither installed, so it stays hidden |
| Audio and video | PipeWire + WirePlumber | |
| Printing, scanning | CUPS + cups-browsed, ipp-usb, SANE airscan | Dux printer panel via cups-pk-helper |
| Search index | Dux Search (`dsearch.service`) | |
| Calendar | Dux Calendar (`dcal.service`) | From login only when it holds something; the launcher opens it at any time, and the shell's calendar card follows from the next login |
| X11 apps | xwayland-satellite (started by niri on demand) | |
| Display modes | `display-mode` (wl-mirror + niri IPC) | Changes are transient; Dux owns saved layouts |
| Screenshots, annotation, colour picker | Dux Shell (`dms screenshot`, `dms color`) | `screen-capture` adds the toolbar (a Dux plugin) and text recognition |
| Terminal effects by power source | `terminal-power.service` | Switches Ghostty's cursor trail off on battery (UPower); on mains it rests with the cursor (`pkgs/ghostty`) |
| Screen recording | `screen-record` (gpu-screen-recorder through the ScreenCast portal; wl-screenrec for areas and monitors) | A transient user unit while it records; no daemon |

## Configuration ownership

| File | Owner | How |
|---|---|---|
| `~/.config/niri/config.kdl` | Nix (read-only link) | Validated with `niri validate` at build time |
| `~/.config/niri/dms/*.kdl` | Dux Shell | Included at the end of `config.kdl` (every file Dux writes); `binds.kdl` last, so shell keybinding edits override defaults. `animations.kdl` is empty until a style is chosen in Settings, and then overrides `config.kdl`'s animations. `input.kdl` (touchpad, mouse) is rewritten on every Dux start and replaces `config.kdl`'s touchpad block whole |
| `~/.config/dms/settings.json` | User | Seeded once (24 h clock, idle and lock policy, Windows reboot target); the look (theme, fonts, icons, translucency, geometry, motion) managed |
| `~/.config/dms/plugin_settings.json` | User | Seeded once: switches the capture toolbar's plugin on |
| `~/.local/share/icons/dux-icons-dms-*` | Dux Shell | The Dux Icons pack, generated from the theme and set for GTK and Qt by Dux |
| `~/.config/dms/themes/mineral-jade.json` | Nix (read-only link) | Dux custom theme generated from the palette |
| `~/.config/gtk-{3,4}.0/gtk.css` | Nix (read-only link) | Imports Dux's `dank-colors.css` |
| `~/.config/qt{5,6}ct/qt{5,6}ct.conf` | User | Seeded once (Dux colour scheme, fonts); Dux edits them |
| `~/.config/Code/User/settings.json` | User | Seeded once (nixd, formatter, telemetry off); theme, fonts and caret managed |
| `~/.config/zoomus.conf` | User | Seeded once (PipeWire screen sharing) |
| `~/Templates/*` | User | Seeded once: blank Office files for *New document* in Dux Files |
| `~/.vscode/argv.json` | User | Seeded once; that sign-ins go to the GNOME Keyring is managed |
| `~/.config/ghostty/power.conf` | `terminal-power` | There only on battery |
| `/etc/xdg/mimeapps.list` | Nix | Defaults. Choices made in apps go to `~/.config/mimeapps.list`, which wins |
| `/etc/dms/cli-policy.json` | Nix | Blocks `dms setup` (NixOS owns PAM, packages, compositor config) |
| `~/.config/fcitx5/profile` | fcitx5 (synchronised) | Input-method list from `/etc/xdg/fcitx5/profile`, applied on every activation (live over DBus) |
| `~/.config/fastfetch/config.jsonc` | Nix (read-only link) | Generated with its logo, rendered at build time (`modules/home/shell/fastfetch/logo.py`) |
| `~/.local/share/fonts/windows` | User | `import-windows-fonts` (never in Git or the store) |

"Seeded" means written by `modules/home/seed.nix` during activation only if the file is
missing. To return to the repository's defaults, delete the file and rebuild (or run
`systemctl restart home-manager-$USER`). "Managed" keys of a seeded JSON file are merged
into it on every activation (`jq '. * managed'`, only when that changes the file); all other
keys stay as the user or the application left them.

## State inventory

| State | Location | Protection |
|---|---|---|
| Configuration | this repository | Git, GitHub |
| User data, app state, credentials stores | `/home` (btrfs subvolume) | btrbk hourly snapshots; restic (when enabled) |
| Wi-Fi and VPN profiles | `/etc/NetworkManager/system-connections` | restic |
| Bluetooth pairings | `/var/lib/bluetooth` | restic |
| Fingerprints | `/var/lib/fprint` | restic (templates are device-specific) |
| Printer queues | `/var/lib/cups` | restic |
| Password hashes | `/etc/shadow` (`users.mutableUsers = true`) | Not backed up: set again with `passwd` |
| Containers and images | `/var/lib/docker`, `~/.local/share/containers` | Rebuildable; excluded from backups |
| Nix store, system generations | `/nix` (btrfs subvolume) | Rebuildable from the repository |

## Local packages

| Package | Purpose |
|---|---|
| `display-mode` | Presentation modes on niri (mirror with wl-mirror, extend, single display), `Super+P` menu |
| `emoji-picker` | Emoji and symbols by name, in English or Vietnamese (Unicode, CLDR), in Dux's menu, `Super+.` |
| `removable-drives` | Notification with an *Open* button for a drive that is plugged in |
| `screen-capture` | The capture key (`Super+Shift+S`, `Print`): toolbar plugin for Dux Shell, text recognition (Tesseract, ZBar) |
| `screen-record` | Hardware-encoded recording of a window, a monitor or an area, `Super+Alt+V` |
| `showcase` | Terminals of every shape, arranged on the wallpaper, `Super+Alt+F` |
| `desktop-mode` | Says `dark` or `light`, for programs with colours of their own |
| `terminal-power` | Switches the terminal's cursor trail off while on battery |
| `touchpad-gestures` | Commands for four fingers to the side and the four-finger tap |
| `window-snap` | Window keys as on Windows and GNOME: halves, fill, hide, arrange |
| `import-windows-fonts` | Copies fonts from the Windows partition (read-only mount) or any directory into `~/.local/share/fonts/windows` |
| `boot-splash` | The nixos-chase splash with a script of our own, which centres it on what every display shows; called by `modules/nixos/core/boot.nix`, not in the overlay |
| `fontconfig-fallback` | Generates the explicit fallback order over every installed Noto family (see docs/fonts.md) |
| `nm-connection-editor` | NetworkManager's editor without nm-applet's autostart agent |
| `ghostty/` | The nixpkgs package with one patch: the cursor trail's animation ends when the cursor rests. An idle terminal on mains power takes about 3 W less |
| `fcitx5-lotus` | A newer Lotus than nixpkgs has, with its native Wayland backend; retires itself when nixpkgs catches up |
| `claude-code/` | The nixpkgs package with a newer official release manifest; refresh command in its `default.nix`, retires itself when nixpkgs catches up |
| `dux/` | The Dux 2.2 suite with dux-qt-runtime, Dux Edit and Dux Icons, from nixpkgs pull requests not yet in nixos-unstable; with the matching NixOS modules (`modules/nixos/desktop/dux-backport.nix`), each retires itself when nixpkgs catches up |

## Notable decisions

- **niri from nixpkgs, Dux from nixpkgs.** Both are tagged releases built by Hydra (binary
  cache, security updates) rather than git flakes. When a Dux release is ahead of
  nixos-unstable, the nixpkgs pull requests' own files are copied into `pkgs/dux` and built
  against the pinned nixpkgs (since December 2026). Taking the packages from a newer
  nixpkgs instead would bring a second Qt: dux-qt-runtime uses private Qt APIs, so it must
  match the Qt of every plugin it loads (qt6ct, Fcitx5, image formats).
- **Systemd session.** niri runs as `niri.service`; Dux and the companion services are
  user units bound to `graphical-session.target`, and XDG autostart works through
  `xdg-desktop-autostart.target`.
- **No compositor mirroring exists in niri.** `display-mode mirror` shows the panel on the
  external display with wl-mirror (screencopy), keeping both at their native modes. See
  docs/presentation.md.
- **Fonts: explicit fallback.** fontconfig's default ranking lets Unifont and Last Resort
  win for scripts that Noto covers. The generated configuration gives a deterministic
  order. See docs/fonts.md.
- **thermald for DPTF, no TLP.** power-profiles-daemon is the power policy. It drives Dell's
  `platform_profile` and Intel EPP, and Dux uses its D-Bus API; TLP would replace it. The firmware
  leaves the sustained power limit to a userspace DPTF policy, which is thermald's adaptive mode.
  Dell's tables choose by the firmware's thermal mode, which follows `platform_profile`, and by mains
  or battery, so the two complement each other. `platform.nix` has the details, docs/validation.md
  the measurements.
- **Kernel:** `linuxPackages_latest`, for current Alder Lake, i915 and Dell platform
  driver fixes. If a release regresses, boot the previous generation from the boot menu, then pin
  a series that works until it is fixed (docs/updates.md, "Kernel regressions").
- **Network: fewer Wi-Fi scans, BBR, the rest as it was.** Measured at home on 1 January 2027
  (docs/validation.md, "Reference values"). A scan delays everything on the air, and two programs
  scanned while the laptop was connected: GeoClue every five minutes, for the shell's weather, and
  wpa_supplicant every 30 seconds while the signal was below the -70 dBm that NetworkManager gives
  it. Neither has a setting, so each gets one other number when it is built (`dux.nix`,
  `networking.nix`). Tying the saved network to its access point would end the second kind too,
  but the laptop could then not join after a change of router. What this machine sends goes by BBR
  instead of CUBIC, whose start-up one scan can end for good, and with a larger send buffer for
  distant servers; to a server nearby BBR is a few percent slower. Left alone, because the
  alternatives were no better: the DNS servers that the network hands out (5 to 6 ms for a name;
  1.1.1.1 took 30, 8.8.8.8 48 and 9.9.9.9 61) and Wi-Fi power saving (a reply after 27.8 ms, and
  after 27.0 with the radio kept awake). How fast the link itself is depends on the signal, not on
  a setting.
- **Top speakers through a quirk alias.** The kernel's fixup for this board's top speakers lists the
  sibling models, not this one. `hosts/inspiron-7620/speakers.nix` names a sibling to the driver
  instead of patching the kernel, stops doing so once the kernel lists this model, and fails the
  build if the alias no longer works. The one-line upstream patch is the lasting fix.
- **No Secure Boot (yet).** Lanzaboote can be added later as a separate, deliberate change
  with key enrollment; it is out of scope here.
- **Apps fill the screen; placing windows works as on Windows and GNOME.** The owner comes from
  both and pressed `Super+F` for nearly every app. So apps open maximized
  (`open-maximized`), only small tools and dialogs float, and a window alone on its workspace
  is no longer centred: niri's `always-center-single-column` held it in the middle, where no
  key could move it. `window-snap` gives the arrow keys their meaning on those desktops on top
  of niri's strip: halves next to each other, fill, a smaller floating window, hide. Floating
  every window instead was rejected: niri draws floating windows above all others, sends one
  that is maximized beneath them, and keeps their size in pixels when the display changes,
  while columns adapt. What opens tiled is an app and is placed; what opens floating is a tool
  and only moves, on every display. (By size, Dux Settings was an app on the panel and a tool
  on the external monitor.) `window-snap watch` notices when an app is made floating by hand.
  Hiding moves the window to the end of the strip rather than to a hidden workspace, because
  niri 26.04 cannot minimize: a parked window that `Alt+Tab` or a link brings back would take
  the user to the hidden workspace. niri's `main` (22 December 2026) has no native minimize either.
- **Keymap: follow a key where Windows and GNOME agree, else keep Dux's or niri's.** The arrow
  keys place the window; with `Shift` they send it to another monitor, with `Ctrl` they go to
  the next window or workspace, with `Ctrl+Shift` they take the window along, with `Alt` they go
  to another monitor. `Super+L` locks: on both desktops it does, and before, it silently moved
  the focus and left the screen unlocked. That ended the vim keys (`H/J/K/L`), which only
  duplicated the arrows; `Super+H` hides, as in GNOME. Modes and states are on
  `Super+Alt`+letter. `Super+Ctrl+←`/`→` do not cross onto another monitor: niri picks "the
  monitor to the right" by direction, not adjacency, so while mirroring it would be the parked
  projector. Keys that do cross (`Super+Alt+←`/`→`, `Alt+Tab`) can land on the mirror there;
  `window-snap watch` gives the focus back, so the slides keep the keyboard. Dux 2.2's
  scratchpad keys are Dux's own except "move the window there", which Dux
  puts on `Super+Shift+S`: that is the capture key (as on Windows), and the move is on
  `Super+Alt+S`. `tests/keymap-check.py` (lint) rejects a key bound twice and a key
  written in the first column of a docs key table that `niri.kdl` does not bind. It checks
  that keys are bound, not what they do, reads only the two ends of a range such as `Super+1` …
  `Super+9`, and none of the variants the prose describes. The VM tests check that every
  bound Dux IPC call exists in the running shell, and press the window and capture keys.
- **Windows of browser extensions float, by app id.** Chromium names them
  `<browser>-<extension id>-<profile>`; their title is `_crx_<id>` or already the page's,
  whichever comes first, so a title rule fails now and then. Web apps have the same form and
  are told apart by their desktop file (`window-snap watch`). Firefox names an extension window
  after it has opened, too late for a rule; the same service floats it. A page's own pop-up
  ("Sign in with Google") cannot be told from a browser window at all.
- **Four-finger gestures without the `input` group.** niri 26.04's gestures are fixed and leave
  four fingers to the side and the four-finger tap unused. `touchpad-gestures` reads the
  touchpad next to libinput; a udev rule opens touchpads, and nothing else, to the user at the
  seat, because membership in `input` would let every program log keystrokes. The kernel
  filters the events, so with fewer than four fingers down the process wakes only when a hand
  comes onto the pad or leaves it. One touch, from the first finger down to the last one up,
  makes one gesture at most, and a swipe needs all four fingers to move: fingers that bounce
  or rest are common. niri follows every four-finger swipe for its overview by the part that
  goes up or down, so the program ends that (`CloseOverview`) once a swipe goes to the side.
- **The touchpad's click method stays libinput's default, by area.** Pressing the lower right
  corner is a right click, as on Windows, which is also how the live session has always
  worked: the clickfinger that the seed carried before never reached it. Clickfinger would
  make the corner a left click; two fingers tap for a right click with either method.
- **Do Not Disturb while mirroring.** niri renders screencopy frames as screen captures, not
  screencasts, and does not report wl-mirror as a cast. So neither the popups' `block-out-from
  "screencast"` nor Dux's automatic Do Not Disturb covers the mirror. The mirror unit therefore holds
  Dux's own Do Not Disturb, instead of a second notification policy, as a lease of a few minutes that
  the guard renews, so that a logout or crash cannot leave it on for good. docs/presentation.md says
  what the user sees of it, and `display-mode.sh` has the rules.
- **Display changes are transactions.** Mode changes and the guard's restore take one lock, and a
  mirror that cannot start or does not come back is undone, so that the projector is never left
  parked out of reach. `External` starts its guard before it turns the panel off.
- **What is blanked in captures.** Dux's surfaces with private content are blanked in
  screencasts only: notification popups and the notification centre, the clipboard history
  window, and the Wi-Fi password and QR-code dialogs. Dux 2.2 draws all pop-outs opened
  from the bar on one surface, so all of them are blanked to cover the clipboard history
  and notification centre among them. The Wi-Fi QR code shown inside the Settings window
  is not blanked: it is part of that window, and blanking Settings whole would hide it
  from every share. Do Not Disturb covers popups in the other cases, and blanking these
  surfaces in screenshots would surprise.
  Password prompts (the keyring's and Dux's polkit prompt), Seahorse and the browser windows
  of password managers are blanked in every capture (`block-out-from "screen-capture"`), the
  presentation mirror and Dux's screenshots included; only niri's own interactive screenshot
  UI would show them, and no key opens it.
- **One capture key.** `Super+Shift+S` starts Dux's region selector at once, as on Windows,
  and a toolbar above it offers the rest. The toolbar is a small Dux plugin that only starts
  commands: Dux takes the screenshots and `screen-record` records. Without it, the key still
  takes an area; what is lost is the first picture of an area recording on a still screen,
  which the plugin prompts for. The community plugins do more in the shell's own
  process (Quick Capture: 30,000 lines, translations included) or need Satty, grim and slurp
  besides.
- **Screen recording: the portal for windows, screencopy for areas.** `screen-record` runs
  gpu-screen-recorder with `-w portal` in a transient user unit. niri therefore treats a
  recording like a meeting's share: Dux holds Do Not Disturb and shows the screen-share
  indicator, and the screencast rules above blank private surfaces. The portal has no areas,
  and gpu-screen-recorder records them only with a `cap_sys_admin` helper, so the
  `programs.gpu-screen-recorder` module stays off and wl-screenrec records areas and whole
  monitors, without a dialog. (wf-recorder is only the fallback for when the GPU cannot encode: here
  it took 24 frames in the time in which wl-screenrec took 120.) niri counts it as a cast too (indicator, Do Not Disturb), but
  blanks only what is blanked in every capture. It takes one audio device, so the microphone's
  ports are linked to its stream in PipeWire. Its own MP4 would be lost if it ended halfway, for
  example when niri quits at sign-out, so it sends the encoded stream to ffmpeg, which writes a
  hybrid fragmented MP4 as gpu-screen-recorder does: playable at any moment, an ordinary file at
  the end. Kooha fails on niri 26.04 (niri #4393); OBS adds 891 MiB.
  The dialog's "Remember" choice is kept by the portal and `~/.local/state/screen-record`.
- **No render control in Dux until niri frees its frames.** While the session is locked with the
  displays off, niri 26.04 frees no buffers, and Dux 2.2's render control draws a new one every
  second. On 24 December 2026 the shell grew to 33.7 GB of memory and 18.4 GB of swap in 33
  minutes and was killed by the kernel (dux-shell #4705; niri `a5920c9c` fixes it).
  `dux.nix` switches render control off for niri 26.04 and its point releases and on again for
  the next one.
- **Raw keyboard access.** The udev rule that lets web configurators talk to keyboards and mice
  opened every HID node, the ones that keystrokes come from included: any program could have
  logged passwords typed on an external keyboard. It now reads each node's report descriptor and
  leaves those that carry keys closed, and Logitech's receivers as a whole.
- **The showcase's shapes are window rules.** niri rounds each corner of a window as far as it is
  told and clips, blurs and frames it accordingly. So a terminal can be a capsule, a leaf or a
  bowl. The rules are at the end of `niri.kdl`, because Dux's fragment gives every window the
  same corners. The windows float, since only floating ones are placed freely, and are plain
  terminals with the everyday configuration.
- **The showcase's trees are chosen.** cbonsai grows at random, and most trees leave half of the
  leaf empty. A dozen seeds that fill it are planted in turn, the best of some thousand.
  Its aquarium is patched (`aquarium.patch`): the original counts its fish for a whole screen and
  would give a window a hand high four of them.
- **One tool for each job.** What Dux or another tool here already does is not installed twice:
  Dux GOP is the system monitor (no htop or btop) and shows how full the disks are (no duf), Disk
  Usage Analyzer finds what takes the space (no ncdu), nano is the terminal's editor (no vim), VS
  Code shows changes and history (no lazygit), Dux Edit opens Markdown (no glow), and `ls` and
  `tree` list files (no eza). Some look alike and stay: Volume Control moves an app to another
  output, which Dux cannot; Clocks has alarms and timers. `tests/policy.nix` keeps it that way.
- **The clipboard has a second service.** `wl-clip-persist` takes over what is copied, which Dux
  does not do. What a password manager marks as a secret stays with it, so it ends with the
  manager and its own timer, and Dux does not record it either.
- **Selection checkboxes are a patch.** Dux Files 2.2.1 has none, and no issue asks for them.
  `pkgs/dux/patches` adds them to the shared file browser; upstream's own interface tests pass
  with it. It retires itself when the sources have the setting, and fails the build when a
  release no longer fits.
- **Drives are announced, not mounted.** Mounting a drive when it is plugged in would run the
  kernel's file system drivers on it even while the screen is locked. `removable-drives` shows a
  notification, and its button mounts and opens the drive.
- **Pointer devices belong to Dux.** niri replaces a touchpad section instead of merging
  it, and Dux rewrites `dms/input.kdl` on every start. So the touchpad choices live in
  Dux's settings: tap, typing detection and natural scrolling are Dux's defaults, and
  `dux-preferences.json` seeds the pointer speed. The block in `niri.kdl` is only the
  fallback until Dux starts.
- **Five generations, two seconds to choose.** Replayed on this machine's December, a boot menu of
  5 held a generation with the previous nixpkgs, kernel included, 95 % of the time, one of 3 only
  42 %. What takes the space is not the number of generations but the number of nixpkgs revisions
  among them: 4 to 17 GiB each, against 10 to 500 MiB for a rebuild on the same inputs. So garbage
  collection also keeps everything from the last 14 days, for a week with many rebuilds. Its number
  comes from the boot menu's, because an entry whose files are gone would not start.
