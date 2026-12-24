# Validation

## Automated checks

`nix flake check` runs everything below (`-L` for logs). Individual checks:
`nix build .#checks.x86_64-linux.<name> -L`. CI runs all of them, the VM tests with KVM, for
every push to `main`, every pull request and the weekly input update, which reaches `main`
only when they pass (docs/updates.md).

| Check | What it proves |
|---|---|
| `toplevel` | The complete system and Home Manager configuration evaluates and builds: all options exist, the niri config passes `niri validate`, the fontconfig fallback is valid XML, local packages build (Lotus 7.1.0 runs its 61 upstream tests) |
| `lint` | nixfmt, statix, deadnix, shellcheck (all shell scripts), actionlint (workflows); the copied nixpkgs files of the Dux backport are format-checked only, like the generated hardware configuration |
| `fonts` | 31 characters across scripts resolve to the intended family through the built system's real `/etc/fonts` (Inter for Vietnamese, Noto per script, regional CJK by language, Plangothic for CJK Ext. C-I, Last Resort only where nothing else exists) |
| `policy` | Every default application is installed; every visible launcher entry starts a program that exists; nothing starts Docker by itself; `sudo` waits at most ten seconds for a finger; Brave Origin is the default browser; Dux Edit is the default text editor; no Quickshell, fcitx5-configtool or GNOME Text Editor in the closure; niri is the only session; no competing notification, polkit, network or idle agents (autostart resolved with XDG precedence); portal routing; Dux admin policy keys; PAM order (fingerprint first for sudo/polkit, never for login, greeter or lock password); no sshd; managed niri config; well-formed XDG user dirs; only free font packages; no second tool for a job that one here already does |
| `tools` | `import-windows-fonts`: copies (following symlinks) as regular files, skips non-fonts, idempotent, `--list`, `--remove`. `touchpad-gestures`: 17 touches as the kernel reports them, among them a resting thumb, bouncing fingers and five fingers. `showcase`: its windows stand apart on six sizes of screen, to either side, none smaller than Ghostty allows, and leave room for the wallpaper; against a stand-in for niri it opens at once on seven screens, at five scales and under bars of three heights; niri's rules for their shapes name windows that exist; the programs that need no more than a terminal run (the others in `desktop`). `terminal-power`: the trail goes off on battery and comes back. The interactive shell with the user's files: reports the exit status of a command to Ghostty, keeps history at once, completes without regard to capitals |
| `theme` | Mineral Jade legibility (WCAG 2.x): body text ≥ 7:1 on every surface, secondary/muted text, accents used as text and ANSI colours ≥ 4.5:1, text on accent fills and containers, strong outlines ≥ 3:1, in dark and light |
| `desktop` | QEMU VM with the real modules: boots to the Dux Greeter, signs in by keyboard (GNOME keyring unlocked by the password), then checks Dux Shell, Files and Calendar services, notifications served by the shell's interface process (`dms qs`, dux-qt-runtime), bar pop-outs covered by the screencast blanking rule, the Dux Icons pack built from the theme and set for GTK, the ScreenCast/Screenshot/FileChooser/Settings/Inhibit portals and the Dux Files portal backend, Fcitx5 with German (US) + Lotus as written by the profile sync, a Ghostty window into which real Right Alt key presses type `äöüßÄ€` and a Compose sequence types `„` (through niri, fcitx5's de(us) key state and text-input-v3), wl-mirror capturing a niri output, `display-mode` mode switching and its unplug guard, the wallpaper shown by `wallpaper-preload` from the start of the session and handed over to Dux Shell's own (swaybg gone), copied text that outlives its app, what opens mail links, LaTeX, notebooks and Matroska files, the showcase, whose windows have their sizes and shapes on a slow machine too, and nothing left of it afterwards, and no failed system or user units. Screenshots are kept in the result |
| `interaction` | The same VM and session, used: real key presses, pointer movements and a USB stick (QEMU), and real touches (a uinput touchpad with this pad's size). Apps open filling the screen, while dialogs, tools and the windows of browser extensions float (by the names Brave and Firefox give them); every window key (halves, thirds, swap, fill, shrink, hide, arrange, moving a small window); two halves that stay together, also swapped or taken apart with the mouse, fill when one closes or leaves, and take in the next app; two monitors: sending a half away, going there, `Alt+Tab` across, unplugging one; the presentation mirror that does not keep the keyboard; three- and four-finger gestures, one of them climbing; the capture key with its toolbar (an area, the screen), text recognition in English and Vietnamese, recording an area of a still screen with sound and right colours, Do Not Disturb meanwhile, one press too many at the end, a recorder that is killed; an emoji by its Vietnamese name into a terminal; a stick with a Vietnamese name that is announced and mounted only when opened, in Dux Files; `Super+B`; `Super+L` and unlocking. `Super+Alt+F` opens the showcase, on a workspace of its own even when one leaves while it opens, and ends it. The user can read the touchpad's event device and no other, and of a keyboard only the interface that VIA configures it through (three virtual HID devices) |
| `splash` | QEMU VM with the panel's 3072x1920: the boot splash's logo sits exactly where a centred frame puts it (measured on screenshots, glitched frames skipped), and still does on both displays after a second, wider (3440x1440) GPU appears while it runs, as i915 and the external display do a moment after Plymouth starts on the laptop. The package's own script fails this (184 px to the left) |

The VM renders in software (no virgl in the build sandbox), so it proves integration, not
GPU paths; the test sets Mesa's software path for that reason only.

Also run before committing: `nix develop -c gitleaks git --redact .` (secret scan of the
whole history).

### Results of the rebuild (2026-12-10, nixpkgs `f13cc22`)

- All checks above pass; `desktop` completes in about one minute of VM time.
- System closure: about 17 GiB (fonts, ONLYOFFICE, Zoom, VS Code, browsers, toolchains).
- `switch-to-configuration dry-activate` against the running "No desktop" system: remounts
  the btrfs subvolumes with the new options, replaces resolvconf with systemd-resolved,
  restarts NetworkManager and nix-daemon; no errors.
- ESP: 58 MiB used of 2 GiB; a generation adds a 15 MiB kernel and a 58 MiB initrd, so 20
  generations fit even with a different kernel in each.

Local package checks run at build time as well (Lotus' upstream tests).

### Mineral Jade, input and fonts (2026-12-10, on the hardware)

- `nixos-rebuild switch` live: Dux switched to the custom theme; GTK, Qt, Fcitx5 and niri
  colours regenerated from it; fcitx5 took the German (US) + Lotus list over DBus and loaded
  `luaaddonloader` and `umlauts` after a restart; no failed system or user units.
- btrbk (now root with the btrfs-progs backend) creates `/.snapshots/home.<timestamp>`.
- 182 Windows font files (90 families) imported; `fc-match` resolves Calibri, Cambria,
  Cambria Math, Arial, Times New Roman, Courier New, Segoe UI, Consolas, Symbol, Wingdings
  and the CJK UI fonts to the originals, and ONLYOFFICE's own index (`AllFonts.js`, built
  headless under Xvfb) lists all 182 files with their bold/italic faces.
- `fwupdmgr get-updates`: no updates available (nothing applied). VA-API (iHD), audio sinks,
  Bluetooth, CUPS, power profiles and fprintd verified.

### German on Right Alt, splash, fonts, fastfetch (2026-12-10, second pass)

- The Lua umlauts addon is gone: fcitx5 normalises letters pressed with Alt to upper case
  before addons see them (`Key::normalize`), which is why it only produced Ä/Ö/Ü. German
  (US) now types with xkeyboard-config's de(us) through fcitx5's own key state; the VM test
  types `äöüßÄ€` and a Compose `„` with real Right Alt key presses. Live, fcitx5 reports
  `"keyboard-de-us" ""` and no longer loads `luaaddonloader`.
- Splash: `nixos-chase` (recoloured) is in the initrd (`/etc/plymouth/themes`),
  `plymouthd.conf` has `DeviceScale=1`.
- Fonts: Aptos (28 files, Microsoft download) imported; `fc-match` gives native hinting and
  no embedded bitmaps for the Microsoft files only (Inter and Noto Color Emoji unchanged),
  "Aptos" resolves to the text face; ONLYOFFICE's index lists Aptos, Aptos Display, Mono,
  Narrow and Serif with all four styles.
- fastfetch prints exactly 35 lines, the logo's height in rows.

### Splash layout, fastfetch rail (2026-12-10, third pass)

- The splash was off centre on the laptop because the package's script places the logo once,
  on the firmware framebuffer; i915 then brings up the panel and the external display,
  which widens Plymouth's canvas. Reproduced in the `splash` check (the package's script:
  184 px to the left, which is (3440 − 3072) / 2); `splash.script` lays out on the area
  every display shows and again whenever it changes, and passes.
- Now the glitch variant, 720 px frames (the logo 468 px tall, 1.5 times before), drawn 1:1
  on the panel; 30 distinct files for the 48 frames, each loaded once.
- fastfetch: one rail from user@host through the sections to the colour swatches, still
  35 lines.

### Splash colours, fastfetch logo (2026-12-10, fourth pass)

- Splash back to the author's own colours (blue logo, white "NixOS", neon glitch) on pure
  black; the loop starts on the glitch burst (frame 30 of 48) instead of reaching it after
  2.3 s. Layout, size and frame sharing unchanged; `splash` passes.
- fastfetch logo: 29 rows (was 35) and 74 columns, three rows from the top, centred beside
  the 35 lines of text.

### Grey screen after signing in (2026-12-10)

- The journal of a sign-in: niri shows the outputs at 12.19 s, Dux Shell's QML is loaded
  at 14.40 s ("Configuration Loaded", 1.9 s of it), and only then is its wallpaper drawn;
  meanwhile niri showed its grey overview backdrop. Quickshell keeps no compiled-QML cache
  for the shell (it loads it through its own file system), so every sign-in pays this.
- `wallpaper-preload` (swaybg, started with Dux Shell) shows the wallpaper in the meantime
  and hands over once Dux's wallpaper surface is up; run live: wallpaper resolved, swaybg
  started and stopped after the handover. The backdrop is black. `desktop` checks the
  handover in the VM.

### Dux GOP, Dux preferences, system review (2026-12-10)

- Dux GOP 2.1.1 (`dgop`) installed; on the hardware `dgop cpu` reads the i7-12700H, and
  Dux rendered `~/.config/dgop/colors.json` in dark Mineral Jade after a light/dark
  switch. `desktop` reads `dgop memory` in the VM.
- The owner's Dux Settings choices (32 keys, plus AC suspend after 20 min) are in
  `dux-preferences.json`; the seed built from the repository equals the live
  `settings.json` except Dux's own bookkeeping (`configVersion`,
  `dmsWindowsFloatingSeeded`, `builtInPluginSettings`). The switch left the live file
  unchanged.
- Review of the running system: no failed units; boot 15.1 s (firmware 5.8, loader 3.4,
  kernel 0.8, initrd 2.4, userspace 2.7). The loader time was the visible 3 s menu, now
  hidden (`timeout 0` on the ESP). Error-level journal lines are dbus-broker's duplicate
  service names (the session bus reads the system profile through both its config and
  `XDG_DATA_DIRS`; first copy wins), the USB-C `ucsi` firmware timeout, and session
  teardown at sign-out; none needs a change. The keyring is unlocked after sign-in.
- Housekeeping already in place: weekly GC (30 days), store optimisation, 20 boot entries,
  zram, continuous TRIM, systemd-oomd. Root uses 4% (27 of 728 GB).

### Local clean-up (2026-12-10)

- Remote: only `main`; old tags, the 3.1 release, the extra branches and the pre-rebuild
  Actions runs removed (all tagged commits are in `main`; a bundle of every former ref is
  kept off-repo).
- Nix uses XDG locations (`use-xdg-base-directories`): `~/.nix-profile` and
  `~/.nix-defexpr` (links to channels this system does not use) are gone and stay gone.
- Installer leftovers removed: `/etc/nixos/{configuration,hardware-configuration}.nix`
  (hardware facts identical to `hosts/inspiron-7620`), root's channel file.
- Generations 1-10 (the intermediate states of the rebuild) deleted; the boot menu holds
  the current and previous generation. GC freed 4.2 GiB; the store is 21 GB.

### Reboot to Windows Boot Manager (2026-12-11)

- The power menu entry did nothing: Dux sets the one-time EFI BootNext with
  `pkexec efibootmgr --bootnext 0001`, and NixOS 26.11 made the setuid pkexec wrapper
  opt-in (`security.polkit.enablePkexecWrapper`), so pkexec stopped at "must be setuid
  root" before any prompt. The same broke battery charge mode and the task manager's
  root actions. The wrapper is enabled in `desktop/dux.nix`.
- On the hardware: `/run/wrappers/bin/pkexec` is setuid and first on Dux's PATH; Dux's
  own parser finds `Boot0001` "Windows Boot Manager" matching the saved entry; the
  firmware accepts BootNext 0001 (set and cleared again, BootOrder unchanged). `desktop`
  checks the wrapper in the VM. The reboot itself is in the hardware checklist.

### Update pipeline and CI (2026-12-13)

- CI on a GitHub-hosted runner (4 vCPU, KVM): evaluation, lint and secret scan 42 s; system
  closure 5–6 min (cache.nixos.org serves about 1700 of ~2000 paths; Lotus with its tests,
  VS Code, Zoom, Claude Code, glibc locales and cups are built); every check including both
  VM tests 3 min (`desktop` script 107 s, `splash` 35 s, the guest kernel reports KVM);
  package diff 17 s. About ten minutes a run; 87 GiB free, so no disk clean-up.
- magic-nix-cache: GitHub throttled it four seconds into the system build ("rate limit
  exceeded"); it uploaded nothing and left about 4000 failed lookups in the log. Removed
  (docs/updates.md, "Binary cache").
- Update workflow, run by hand: GitHub Actions opens the pull request (the setting that made
  the 2026-12-12 run fail is on), the commit carries the pending CI status, and CI is
  dispatched on the branch. A second run reports "#2 already proposes these inputs on the
  current main" and pushes nothing. GitHub queued the bot pull request's own `pull_request`
  run as waiting for approval, as documented; ci.yml now skips lock-only pull requests.
- Branch and pull-request handling (fresh, identical, newer, someone else's commits, nothing
  to update) and the report-and-merge step (pass, main moved on, refused, failure, draft,
  superseded commit, no pull request, slow merge detection) checked against a local remote
  with a stubbed `gh`.
- This week's update (#2: nixpkgs `f13cc22` → `a349d4b`, Home Manager, nix-packages),
  refreshed by the new workflow: CI passed every check, both VM tests included (system and
  tests 8.5 min), put the nvd diff in the pull request (14 entries, among them Firefox
  161.0.1 → 162.0 and Mesa 26.3.1 → 26.3.2) and fast-forwarded `main` to the tested commit
  `52d5c47`; GitHub marked #2 merged and the branch was deleted. The refresh queued no
  `pull_request` run.
- `nix eval` of a clean checkout and of `git+file:…?rev=` give the same toplevel store path,
  so CI and the laptop compute the same system for a commit.

### First boot of a CI-merged update (2026-12-13)

- Generation 14 runs `rwcna93…-nixos-system-inspiron-7620-27.05.20261209.a349d4b`, the
  path CI built and tested for `52d5c47` (`nixos-version --json` reports that revision);
  kernel 7.3.8.
- No failed system or user units; boot 15.3 s; the journal holds no warning or error the
  previous boot did not.
- `nix store verify --no-trust -r /run/current-system`: 1979 paths intact; btrfs device
  stats all zero.
- VA-API (iHD), the panel at 3072x1920 (scale 1.5) beside a 3440x1440 HDMI monitor at
  100 Hz, PipeWire with the HDMI sinks, Wi-Fi, a Bluetooth keyboard, Fcitx5 and the
  unlocked keyring verified; btrbk took its hourly snapshot; `fwupdmgr`: no updates.

### Desktop audit: mirroring, touchpad, keymap, boot (2026-12-14)

Measured on generation 14 before the changes:
- **Boot: 20.2 s.** Firmware 6.0 s, loader 3.4 s, kernel 0.8 s, initrd 2.5 s, and
  userspace 7.5 s. `graphical.target` was reached 2.2 s into userspace; the rest was
  fstrim, nix-gc and fwupd catching up after the machine had been off.
- **Correction to the 2026-12-10 record: the boot menu was never hidden.** NVRAM holds
  `LoaderConfigTimeout` = 2, which systemd-boot prefers to `timeout 0` in `loader.conf`.
  The menu appeared 37 ms after the loader started, and the kernel started 2.77 s later.
  The loader took 3.3-3.4 s on all 15 recorded boots. Removing the variable is an owner
  action (hardware checklist).
- **Suspend reaches S0ix.** The last lid-closed suspend lasted 4132 s, of which 4127 s
  were in S0ix (`last_hw_sleep`, measured with the command under Power measurements). The
  day's two suspends both succeeded.
- **Battery: 76 % of its design capacity** (5.64 of 7.39 Ah), charge mode Adaptive.

Found by reading the niri 26.04, Dux 2.1.2 and wl-mirror sources; the tests could not
show these:
- **Notification popups reached the projector while mirroring.** wl-mirror's screencopy is
  a screen capture to niri, not a screencast, so neither `block-out-from "screencast"` nor
  Dux's automatic Do Not Disturb applied. The same gap exposed the keyring prompt and
  Seahorse.
- **The touchpad ran libinput's default button areas, not clickfinger.** Dux's
  `dms/input.kdl` replaces niri's touchpad section instead of merging with it.
- **The kernel command line carried `splash` twice.**
- **The keymap mixed two conventions** (see architecture.md).
- **While mirroring, `Super+→` at the last column focused the projector's mirror
  window,** because niri picks the monitor to the right by direction, not adjacency.
- **`XF86TouchpadToggle` spawned a niri action that 26.04 does not have.**
- **Some state changes were invisible:** Dux's power-profile OSD and the bar's Do Not
  Disturb icon are off by default.
- **Dux's cheat sheet showed raw action names for ten binds.**
- **The cast-target keys contradicted niri's and Dux's next defaults.**
- **Comments that live state or upstream sources contradict:**
  - LVFS has no BIOS for this model;
  - thermald would complement power-profiles-daemon, not compete;
  - Avahi announces the machine on every network;
  - the weekly Docker prune starts dockerd;
  - the Podman user socket was enabled twice.

Found by an independent review of those commits, and fixed:
- **The mirror's first Do Not Disturb hold could outlive it.** Signing out while mirroring
  stopped Dux before the release, so Do Not Disturb stayed on in the saved session. It
  also mistook Dux's screen-share hold for the user's, and cut a timed Do Not Disturb
  short. The hold is now a renewed lease of a few minutes (architecture.md).
- **The "Mirroring displays" notification was held back by that Do Not Disturb.**

Automated, on the resulting commits:
- `lint` passes, including the new keymap check. It parses 156 bindings and the 73 keys
  in the desktop guide's tables, finds no duplicates, and finds every documented key
  bound.
- `fonts`, `policy`, `tools`, `theme`, `toplevel` and `desktop` all pass.
- New in the VM test:
  - the mirror's Do Not Disturb hooks, run from transient units, hold Do Not Disturb as a
    lease that the guard renews and Dux's timer ends, leave an indefinite one alone, and
    keep and restore a timed one;
  - every bound Dux IPC function exists in the running shell, every bound command is on
    the user manager's PATH (which niri spawns with), and every action spawned
    through `niri msg action` exists;
  - key presses through QEMU toggle Do Not Disturb (`Super+Alt+D`) and switch
    workspaces (`Super+2`, `Super+Backspace`);
  - `display-mode menu` opens one menu at a time, and a second press never asks Dux.
- `dms keybinds show niri --path` on the new `niri.kdl` names every bind.
- gitleaks finds no leaks.

### Speakers, power, recording, app portfolio (2026-12-15)

Measured on the running system (generation 14, before these changes):
- **Top speakers: the codec's quirk table does not list this SKU.** The ALC295 reports
  subsystem 1028:0b3c, which the kernel's table lacks (7.3, 7.4-rc7 and for-next all list
  only the sibling SKUs 0b37, 0b71 and 0c28). The driver therefore falls back to a pin
  match (`picked fixup ... (pin match)`), which leaves the top speakers' pin 0x17
  unconfigured. `audio.nix` now aliases the SKU to 0b71, whose fixup configures it; the
  upstream patch is the same one-line table entry. Not yet confirmed on the hardware.
- **The sustained power limit is 20 W in every profile.** PL1 reads 20 W through MMIO
  and 70 W through the MSR in Power Saver, Balanced and Performance; the lower one
  applies. Under an all-core load, Balanced and Performance both boosted to about 2.9 GHz
  for the first seconds, then settled at 1.24-1.35 GHz with the package at 56-58 °C. The
  int3400 DPTF device offers no passive or active policy, and its data vault allows PL1
  from 8 to 53 W. thermald's adaptive mode is now on to apply those tables.
- **Suspend drain could not be measured from history.** All four suspends in the journal
  (2026-12-10 to 12-14) were started from the session (`systemctl suspend`) on AC with the
  battery full, and logind recorded no lid event in any of the 20 boots, so UPower's
  history holds no on-battery suspend. The overnight test below remains.
- **No i915 or DRM warning in any of the 20 boots.**
- **Idle cost of the session**, over 30 s with only the 3440x1440 monitor at 100 Hz (panel
  off): niri used 0.07 % of the render engine and 0.4 % of one CPU; Dux Shell 0.04 % and
  0.33 %. Ghostty used 12 % of the render engine while focused, with a terminal program
  redrawing. Its animated cursor shader (`custom-shader-animation`) renders every frame
  while the window is focused; `custom-shader-animation = false` would stop that, at the
  cost of the trail's motion. The share of each was not separated.
- **Meetings:** the ScreenCast portal (version 5) offers monitors, windows and virtual
  outputs; the camera portal sees the webcam, which PipeWire lists once (V4L2; the
  libcamera device creates no second node); Zoom's PipeWire sharing is seeded on.
- **System closure: 17,783.0 → 17,806.2 MiB** with the application changes (built and
  measured with `nix store diff-closures`). The recorder adds 35.3 MiB, most of it its
  patched FFmpeg. Removing p7zip (12.6 MiB), dust (3.2 MiB), btop (2.3 MiB) and
  traceroute saves 18.2 MiB, of which 7-Zip's own build takes back 6.1 MiB; mpv's MPRIS
  script adds 46 KiB.

Found by reading the sources and fixed:
- **The media keys could not control mpv.** mpv has no MPRIS of its own, so neither the
  play/next keys (Dux's `mpris` IPC) nor Dux's media panel saw it. The new build, run on
  the laptop, registers `org.mpris.MediaPlayer2.mpv.instance-…` next to Brave's player.
- **fcitx5 kept a second clipboard history** next to Dux's and took `Ctrl+;` from GTK's
  emoji chooser.
- **Comments and docs that the sources contradict:** the launcher has no calculator (a Dux
  plugin, not installed); only Papers and Font Viewer ship thumbnailers; Papers still
  brings Nautilus' package into the closure; nh no longer uses nvd.
- **display-mode:** a Dux restart while mirroring dropped the Do Not Disturb hold; a crash
  or power loss could leave Do Not Disturb on for good; mode changes could interleave; a
  mirror that failed to start or crashed left the projector parked out of reach (see the
  display-mode decisions in architecture.md).

Found by an independent review of those commits, and fixed:
- **The mirror's guard took a wl-mirror restart for a mirror that had stopped.** While
  systemd ran the stop hook, the unit was "deactivating", which the guard did not count as
  running. It then moved the projector next to the panel and exited, while systemd
  restarted wl-mirror unguarded. A failed mirror also handed back its Do Not Disturb lease
  at each restart, and a mode change could stop the guard in the middle of a renewal.
- **Dux's polkit prompt was not blanked.** The normal prompt is a window of the shell, not
  the layer surface the rule matched (that one is only used by the system-update panel).
- **screen-record:** two quick presses could start twice and later stop a real recording
  as if its picker were still open; the comment on the portal's app ID was wrong.
- **Comments:** Dux Files does not call ripgrep, fd or poppler-utils; the restart count is
  two within 30 s.
- **The speaker alias** now also checks that 0b71 still shares the fixup of 0b37 and 0c28
  (number 302 in 7.3.8), so a remapped entry fails the build.

Automated, on the resulting commits:
- The desktop VM test now also checks:
  - concurrent display changes wait for each other;
  - the guard stays through a mirror's restarts (stop hook included) and falls back once
    systemd gives up;
  - the mirror's lease survives a shell that does not answer, is taken again if it
    lapsed, and is settled at the next session start with the user's own deadline;
  - Dux's polkit prompt opens as a window with the app ID and title the blanking rule
    matches;
  - `Super+Alt+V` starts a recording unit, and a failed recording (the VM has no GPU
    encoder) reports itself and leaves nothing behind;
  - mpv appears on MPRIS, and fcitx5's clipboard addon is off.

### On the hardware after activation (2026-12-15, generation 15)

Measured after booting generation 15:
- **Top speakers.** The driver gets `hda_model=1028:0b71` and picks the fixup for that
  alias SSID. Autoconfig now lists both speaker pins (`line_outs=2 (0x17/0x14)`); the boot
  before had only `line_outs=1 (0x14)`, from a pin match. Pin 0x17 is an unmuted output on
  DAC 0x03. The mixer now has `Speaker` (pin 0x17, the top pair) and `Bass Speaker`
  (pin 0x14, the bottom pair). A voice test played on all four, on the top pair alone and
  on the bottom pair alone.
- **thermald.** PL1 starts at 53 W (PL2 80 W) instead of 20 W. The all-core load ran on AC
  in Balanced:
  - For the first ~90 s it drew 55-60 W at 2.5-3.5 GHz and peaked at 93 °C. The CPU's own
    thermal throttling engaged for 9.6 s of a 45 s burst.
  - thermald lowered PL1 to 45 W after ~35 s, and the package then settled at 45 W,
    ~2.5 GHz and ~80 °C. Before, it settled at 1.24-1.35 GHz and 56-58 °C.
  - With the CPU idle, PL1 returns to 53 W.
- **Recording.** `screen-record start`, with the source chosen in the portal dialog, kept
  the GPU's video engine 24 % busy (VA-API). The file holds H.264 at 3440x1440 and 60 fps,
  with stereo AAC: 9 s in 1.3 MB. Stopping saved it and sent "Screen recording saved";
  the unit and its state were gone afterwards.
- **Mirroring.** After SIGKILL to wl-mirror, systemd restarted it within 5 s. The guard
  stayed, and Do Not Disturb stayed on until Extend turned it off again. wl-mirror copies
  frames through shared memory: niri 26.04 has no ext-image-copy-capture, and its
  screencopy DMA-BUFs fail to allocate (`on_linux_buffer_params_failed`). That costs
  about 5 % of a CPU with a still screen.
- **Session.**
  - No unit failed, and the errors logged are the same as in the boot before:
    Bluetooth LE audio without ISO sockets, cupsd on the read-only `/etc/cups`, the
    USB-C firmware's PDO query and gkr-pam at the greeter. D-Bus also notes each service
    file it finds twice.
  - mpv registers on MPRIS, and fcitx5's clipboard addon is off.
  - The recorder offers H.264, HEVC and VP9 on the GPU.

Found on the hardware and fixed:
- **Extend put the external display on the wrong side.** Every mode change that did not
  come from a mirror set the display's position to niri's `auto`. That drops the
  configured position (the monitor left of the panel), and once the panel was on again,
  niri placed the monitor after it. From External only through Mirror to Extend, the
  monitor ended at x=5488 instead of 0. A display now keeps its place unless a mirror
  moved it, and the VM test checks this. Activated as generation 16 (`switch`), the same
  sequence returns the monitor to 0,0. After the switch restarted polkit, Dux's polkit
  prompt still appeared.
- **The checklist's crash check used `pkill`, which sends SIGTERM.** systemd counts that
  as a clean stop, so the guard falls back at once instead of waiting for a restart. The
  item now sends SIGKILL.

### Windows, touchpad, capture, everyday gaps (2026-12-23)

Causes found, on this version of niri (26.04) in a nested, isolated session at both
displays' sizes, and in the VM:
- **`Super+F` for nearly every app:** the default column width was half the screen, and no
  rule opened windows maximized.
- **Windows locked in the middle:** `always-center-single-column`. The commands that move a
  column did nothing to a window alone on its workspace, as reported.
- **Bitwarden's unlock window beside the browser:** no rule matched it. Brave Origin 1.101.63
  opens an extension's window as `brave-<extension id>-Default`; its title was `_crx_<id>` in
  one run and already the page's in the next, so a rule by title works only sometimes. With the
  rule by app id it opened in the middle at the 380x630 it asked for.
- **`Super+F` on a floating window:** niri's `maximize-column` ignores floating windows.

Measured:
- A window key takes 30-34 ms from start to finish without a split (Python, compiled ahead; 55 ms
  before). A split waits for both apps to draw their new size, 130-200 ms with a terminal.
- `window-snap watch` holds 8 MB; it and `touchpad-gestures` sleep between events.
- The touchpad (libinput, as root): 114x78 mm, five fingers; its click method is by area. The
  seed's clickfinger had never reached the live session.
- Two fingers to the side in Brave did nothing by default; with
  `TouchpadOverscrollHistoryNavigation` they go back and forward (simulated scrolling).
- Text recognition on interface text (Inter, 13-15 px, light and dark): 1.2% of the characters
  wrong in Vietnamese, none in English, 5% in German (ß), against 3.9%, 0% and 6% without
  the preparation.
- wl-screenrec on this GPU took 120 frames in 4 s where wf-recorder took 24. Its colours were
  off without tags (pure red 220,30,30 played as 235,47,27) and match with them. System sound
  and microphone, linked to one stream, came out equally loud (440 Hz and 1 kHz test tones in
  a separate PipeWire). On a still screen it recorded nothing until the toolbar's plugin gave
  it a first and a last frame.
- Dux Files with the checkbox patch passes upstream's 19 interface tests and its logic tests.
- A running Dux Shell finds the capture toolbar after a switch with
  `dms ipc call plugin-scan scan` and `dms ipc call plugins enable captureToolbar`, without a
  restart (rehearsed in the VM). Until then the capture key takes a plain area.
- System closure +153 MB. `dry-activate`: Home Manager, udevd, polkit and D-Bus are restarted or
  reloaded; niri, Dux Shell and the session keep running.

An independent review then found defects that these tests had not shown. Each was reproduced
and fixed, and all but the last are part of a test now:
- A four-finger swipe to the side that climbed (17° and more in the VM) opened the overview as
  well: niri follows the same fingers.
- Dragging one half with the mouse ended the split and filled the other half meanwhile: niri
  reports a window in the mouse's hand as on no workspace.
- *Open* failed for drives with a space or Vietnamese letters in their name, which `lsblk --raw`
  escapes. A drive that cannot be mounted now says why.
- A second `Super+Alt+V` while a recording was being saved started the next one.
- An area recording was lost if its recorder, or niri at sign-out, ended first. Streamed through
  ffmpeg, 4.8 of 5 s play after either (this GPU, two test tones, a separate PipeWire). With
  ffmpeg itself killed after 10 s of a still picture, 8 s play.
- Of 23 awkward touches (a resting thumb, a finger that bounces, five fingers one after the
  other), 10 were misread; none now.
- After a switch, the gestures had no access to the touchpad before the next boot.
- `Super+Z` could need two presses.
- The keyboard's focus went to the other half and back after a floating window (measured in the
  nested session: three changes of the focus for three steps now).

Activated on the laptop the same day as generation 20, without a reboot, with the external
monitor alone: no failed units; niri took the new configuration and kept the display mode; the
gestures had access to the built-in pad within the first seconds; Dux Shell, still the same
process, loaded the capture toolbar and the one-time settings; Files ran the build with the
checkboxes. The calculator opened in the middle and moved to the left edge in 33 ms, and the
capture toolbar was on the screen about 0.2 s after its command.

Not verified in a VM or by these: recording in the real session, the microphone, the gestures on
this pad, and how the movements look at 100 Hz (checklist below). Of Zoom, only the sign-in
window was seen (`Zoom Workplace`, fixed size); the rule for the meeting goes by its title.

### Memory while locked, showcase, small repairs (2026-12-24)

- **The shell filled the memory while the session was locked.** Locked at 11:14, displays off;
  at 11:47 the kernel killed `dms.service` at 33.7 GB of memory and 18.4 GB of swap, and the
  screen stayed red until the laptop was switched off. Reproduced with Dux 2.2.1 in a nested
  niri 26.04 on this GPU at the panel's size: locked with the displays off, niri held 26 MB more
  every second (543 to 1011 MB in 18 s). Without Dux's render control it stayed at 495 MB. The VM
  does not show it (software rendering).
- **CI:** the display menu test pressed Escape before the menu was on the screen; on the slow
  runner nothing closed it. It presses until the menu is gone.
- **Cursor trail**, terminal at the panel's size with the focus: 16-17 % of the GPU's time on
  mains power, 0.5 % with what `terminal-power` writes on battery (a stand-in for UPower's
  signals, nested session).
- **`display-mode`'s guard** asked niri every two seconds, 23 ms of processor time each, for as
  long as *External only* lasted; reading the connector's state takes 0.03 ms.
- **mpv**, ten seconds of 4K: 9.5 s of processor time decoding H.264 on the CPU, 1.2 s on the GPU.
- **Showcase**, nested at both displays' sizes with the owner's wallpaper: complete after 1 s,
  closed after 0.3 s; 21 % of the GPU's time and 58 % of one processor core while it is open, 2
  % and 37 % while another workspace is shown. With the displays off niri holds as much memory
  as before (419 MB for 30 s), because Ghostty uses its buffers again. Made-up music raises the
  sea in its middle; in silence it rolls on, lower. The chosen trees reach 73 to 87 % of the
  leaf (blocks of 4 by 5 characters, a third of each filled), the average one of cbonsai 45 %.
  Found by the VM, not by the nested session: a Ghostty window allows no size below 360 by 200
  in its first moments, so on a slow machine small windows stayed too large, and never one below
  139 by 126, so on a full HD screen everything waited 15 s for a capsule that could not get as
  narrow as planned. Leaving the workspace while it opened had split it in two. One request to
  niri after the other took half a minute with two monitors in the VM, because niri answers
  between two frames; they go out together now. niri counts positions from below the bar.
- An independent review then found defects that these tests had not shown. Each was reproduced
  and fixed, and those marked * are part of a test now. With the new shell settings every
  failed command was reported to Ghostty as successful*, which would have announced a failed
  build as a success; a number pad's keystrokes stayed readable*; the showcase's windows
  overlapped a bar at the bottom or the right.
- A second review, of the showcase: light mode was never recognised, because Dux writes
  `default` for it and the nested session's stand-in had said `prefer-light`*; on some sizes of
  screen nothing opened*, and at a scale of 125 % its programs began after 15 s*; `showcase
  shot` could take the workspace in view instead; a failing program went unnoticed*; the moon
  asked two web services, and asks none now.
- **Launcher:** ten entries less, all 46 that are left start something.
- **System closure:** +76 MiB, 62 of them LocalSend. The tools that did the job of another one had
  taken 95.

Not verified here: the network's sign-in page, Gmail's window for a mail link, LocalSend with a
phone, VIA with a real keyboard, and battery life (checklist below).

## Hardware checklist (after the first boot)

Things a VM cannot show. Tick them once; repeat the relevant ones after kernel or Mesa
updates.

**Appearance**
- [ ] Bar, launcher, control centre and notifications translucent over a frosted wallpaper; Ghostty translucent and blurred with rounded corners
- [ ] After signing in, the wallpaper appears at once (no grey screen), and the bar follows on top of it
- [ ] Light/dark toggle in Dux switches GTK, Qt, Ghostty and VS Code together
- [ ] Ghostty: bar cursor; a short jade trail when the cursor jumps; `fastfetch`: the carved-jade logomark centred beside the text, undistorted
- [ ] Boot splash: the author's colours on pure black, the NixOS logo with a light running round it, opening with a glitch burst and repeating it every 3.8 s, centred and crisp on the panel, with and without the external display connected

**Boot and display**
- [ ] Dell logo → nixos-chase-glitch splash → Dux Greeter with no boot menu in between: no `/sys/firmware/efi/efivars/LoaderConfigTimeout-*` (else `sudo bootctl set-timeout ""`) and `systemd-analyze` reports the loader at most 1.6 s (reading the kernel and initrd through the firmware takes about 1.4 s), kernel + initrd at most 4 s and `graphical.target` at most 3 s into userspace; `uname -r` is the latest stable series
- [ ] Holding Space during start-up shows the boot menu with the previous generations
- [ ] With an external display connected, the function row's display-switch key (if the keyboard has one) opens the `display-mode` menu once; it may arrive as `XF86Display` or as `Super+P`, and both are bound
- [ ] Plugging or unplugging a display does not open the `display-mode` menu by itself (the keyboard, "Video Bus" and "Dell WMI hotkeys" all report the display-switch key, and ACPI firmware can send it on hot-plug)
- [ ] Internal panel at 3072×1920 with sensible scale; text crisp in GTK, Qt, Brave, VS Code, XWayland (Zoom)
- [ ] `vainfo` reports the iHD driver; a 4K YouTube video plays with low CPU in Brave (`brave://gpu`: video decode hardware accelerated)
- [ ] Brightness keys and OSD; external monitor brightness via DDC/CI
- [ ] Windows starts from F12 (one-time boot menu) and, after adding the reboot target, from the power menu ("Reboot to Windows Boot Manager"); the next boot returns to NixOS

**Showcase and repairs of 24 December 2026**
- [ ] `Super+Alt+F`: the terminals open in both light and dark mode, on the panel and on the external monitor, leave the wallpaper's subject free, and the same key ends them; with music playing the waves follow it
- [ ] Locked for ten minutes with the displays off: `systemctl --user show -P MemoryCurrent dms.service niri.service` is about what it was before
- [ ] Unplugging the charger with a terminal open: `~/.config/ghostty/power.conf` appears and the cursor jumps without a trail; it returns with the charger
- [ ] `sudo -k; time sudo true` without touching the sensor asks for the password after ten seconds
- [ ] A keyboard with VIA is found by its configurator in Brave; `getfacl /dev/hidraw*` lists the user on that interface only
- [ ] A Wi-Fi network with a sign-in page shows *Log in to network*
- [ ] VS Code is signed in (once more if it asks) and `argv.json` says `gnome-libsecret`

**Presentations (HDMI)**
- [ ] Plugging HDMI enables the display at its native mode, extended to the right
- [ ] `Super+P` → Mirror: projector shows the panel, both at native resolution, pointer visible, video smooth
- [ ] `Super+P` → External only / Laptop only / Extend each work
- [ ] Unplug while mirroring or in External only → the panel comes back within ~2 s
- [ ] While mirroring, `notify-send test` shows no popup on either screen (the bar shows Do Not Disturb); after **Extend** Do Not Disturb is off again, and stays on if it was on before mirroring
- [ ] While mirroring, Passwords and Keys (Seahorse) is a black box on the projector and normal on the panel
- [ ] While mirroring, `Super+Ctrl+←` / `Super+Ctrl+→` stay on the panel: the projector's mirror window never takes the focus
- [ ] Signing out while mirroring, then back in: within a minute of signing in, Do Not Disturb is off again (or back at the deadline set before mirroring)
- [ ] While mirroring, `pkill -KILL -x wl-mirror` (a crash): the projector shows the mirror again within about 5 s and Do Not Disturb stays on. Three times within 30 s: the third time the guard switches to Extend with a "Mirroring stopped" notification, and Do Not Disturb ends. A plain `pkill` sends SIGTERM, which systemd counts as a clean stop, so the guard switches to Extend at once
- [ ] External only → Mirror → Extend: the external display is back where `~/.config/niri/dms/outputs.kdl` puts it
- [ ] HDMI audio selectable in the control centre
- [ ] Lid closed with HDMI connected keeps running; lid closed without → suspends

**Meetings**
- [ ] Google Meet in Brave and Firefox: share entire screen, a window, a tab; notifications not visible to others
- [ ] Zoom: PipeWire screen sharing (after the one-time setting), camera, microphone, speaker
- [ ] Dynamic cast target: `Super+Alt+W` / `Super+Alt+M` switch what is shared, `Super+Alt+C` clears it
- [ ] Screen does not blank during a call or video

**Windows and capture**
- [ ] Unlocking Bitwarden in Brave opens a small window in the middle of the screen, not beside the browser
- [ ] Brave, VS Code, ONLYOFFICE, Dux Files, Ghostty and a Zoom meeting open filling the screen (Zoom's main window floats); `Super+←`, `Super+→`, `Super+↑`, `Super+↓` place them without visible jumps, on the panel and on the external monitor
- [ ] `Super+Shift+S`: the toolbar is on the monitor in use; *Draw*, *Scroll*, *Text* (a paragraph in English, Vietnamese and German) and *Colour* work
- [ ] *Record: Area* around a playing video with sound, speaking meanwhile: `intel_gpu_top` shows the Video engine busy, both sounds are in the file and in step with the picture, and the colours match the screen. The same with a slide that stands still: its picture is there from the start
- [ ] `Super+.`, *trai tim*, `Enter` puts a heart into Brave, VS Code, Ghostty and Zoom's chat

**Screen recording**
- [ ] The first `Super+Alt+V` opens the picker; choose the panel and tick *Remember*. While recording, the bar shows the screen-share indicator and Do Not Disturb; `niri msg casts` lists a `PipeWire` cast
- [ ] `intel_gpu_top` shows the Video engine busy while recording, and the CPU stays low
- [ ] A `notify-send -u critical test` during the recording shows on the panel and is a black box in the video; so are clipboard history (`Super+V`, and the bar's clipboard pop-out), Seahorse and an administrator prompt (e.g. Printers → unlock)
- [ ] `Super+Alt+V` again saves a playable file: `ffprobe` shows h264 and aac and the right duration; the notification centre's *Open* plays it
- [ ] The next `Super+Alt+V` starts without the picker; *Screen Recording: Choose Source* asks again
- [ ] Pressing `Super+Alt+V` while the picker is open closes it at once and saves nothing; so does *Cancel*
- [ ] `XF86AudioMicMute` silences the microphone in the recording; logging out while recording leaves a playable file

**Input**
- [ ] Vietnamese (Telex) with `Ctrl+Space` in Brave, Firefox, VS Code, Ghostty, Dux Edit, ONLYOFFICE, Zoom chat
- [ ] German (US): `RAlt+a/o/u/s/e` → ä ö ü ß €, `RAlt+Shift+a` → Ä, in the same apps; under Lotus `RAlt` is plain Alt; Left Alt shortcuts unchanged
- [ ] ONLYOFFICE: a document in Aptos and one in Calibri show those fonts (not substitutes) in the font box
- [ ] Touchpad: tap, natural scrolling, two-finger scroll and pinch, three-finger swipes; disable-while-typing; pressing the lower right corner is a right click, as is a two-finger tap
- [ ] Touchpad, two fingers to the side in Brave go back and forward
- [ ] Touchpad, four fingers: left and right snap the window, also when the hand climbs, and leave the overview closed; up and down open and close the overview; a tap opens the notification centre; three fingers with the thumb resting, or the hand while typing, trigger none of them
- [ ] `powertop` shows no wake-ups from `touchpad-gestures` while nothing is on the pad, and none while one finger moves
- [ ] Media, volume, mic-mute and keyboard-backlight keys; play/pause and next reach mpv as well as Brave
- [ ] `Ctrl+;` in a GTK 4 text field (Papers' search) opens the emoji chooser, and fcitx5 shows no clipboard popup; after changing an option in Dux Settings → Input method, `~/.config/fcitx5/config` still lists `clipboard` under `[Behavior/DisabledAddons]`
- [ ] `Super+Alt+D` shows and hides the Do Not Disturb icon on the bar's control-centre button; `Super+Alt+P` and `Super+Alt+A` show the new power profile and audio output on screen; `Super+Alt+T` switches light and dark (on an install older than these defaults, see "Modes and states" in docs/desktop.md)
- [ ] Two monitors in Extend: `Super+Shift+←/→` sends the window to the other one and `Super+Alt+←/→` moves the focus there; `Alt+Tab` lists the windows of both

**Authentication**
- [ ] `fprintd-enroll`; then `sudo true`, an admin prompt (e.g. Printers) and the lock screen accept the finger
- [ ] After login, Brave / VS Code / Zoom never ask to unlock the keyring

**Power**
- [ ] Lid close → lock + suspend. On opening, without touching anything: the lock screen within 3 s, Wi-Fi within 10 s, the Bluetooth keyboard within 5 s, displays restored; `/sys/power/suspend_stats/fail` stays 0
- [ ] Idle power on battery (panel at 40 %, Wi-Fi and Bluetooth on, no browser), averaged over 3 minutes: at most 7 W (good: 6 W; investigate above 9 W)
- [ ] A lid-closed suspend of 30 min or more spends at least 90 % of the time in S0ix; overnight on battery the charge drops by at most 1 % of full charge per hour (target 0.5 %/h; about 2 %/h means S0ix was not reached)
- [ ] Thermal headroom with thermald: `systemctl status thermald` shows the adaptive policy running without errors; on AC in Balanced, under a 2-minute all-core load (command below), the mean core frequency after 60 s stays above the 1.3 GHz measured without thermald, the package stays below 95 °C, and `intel-rapl-mmio:0` PL1 reads more than 20 W. Idle power on battery does not get worse. If any fails, set `services.thermald.enable = false` (platform.nix)
- [ ] Power profiles change `/sys/firmware/acpi/platform_profile`
- [ ] Battery charge mode: `echo Standard | sudo tee /sys/class/power_supply/BAT0/charge_types` moves the brackets to Standard, and the mode survives a reboot (set it back afterwards)
- [ ] Idle on battery: screen off + lock at 5 min, suspend at 15 min
- [ ] Idle on AC: screen off at 10 min, lock at 15 min, suspend at 20 min

**Devices and connectivity**
- [ ] Wi-Fi (WPA2/WPA3, enterprise if used), VPN import (.ovpn / OpenConnect), Bluetooth headset (A2DP + microphone)
- [ ] Network printer found and prints; USB printer (IPP-over-USB) if available
- [ ] Scanner found in Document Scanner
- [ ] Speakers: `journalctl -k -b | grep 'picked fixup'` ends in `for alias SSID 1028:0b71` (today: `(pin match)`), `/sys/class/sound/hwC0D0/driver_pin_configs` lists `0x17 0x90170150`, and `amixer -c0 scontrols` lists `Bass Speaker`. Covering the grilles on the underside no longer nearly silences the sound, because the top speakers play too (upstream notes a delay of about 0.5 s before they start). The headset microphone, headphones and HDMI audio still work
- [ ] A USB drive shows a notification whose *Open* opens it in Dux Files; plugged in on the lock screen, it is not mounted (`findmnt`). A phone (MTP) mounts from the sidebar; Thunderbolt dock authorized
- [x] `fwupdmgr get-devices` lists the system firmware

**Apps and data**
- [ ] `import-windows-fonts --from-windows` imports; ONLYOFFICE lists the Windows fonts
- [ ] `podman run --rm quay.io/podman/hello`, `docker run --rm hello-world`; Podman Desktop connects
- [ ] `/.snapshots` has hourly `home.*` snapshots after a couple of hours
- [ ] (When enabled) `sudo restic-offsite snapshots` lists a backup after the first daily run

## Power measurements

On battery for at least 10 minutes (on AC the battery reports about 1 mA), profile
Balanced. Idle power, starting a minute after the last input (the screen locks at 5 min):

```sh
for i in $(seq 36); do
  echo "$(cat /sys/class/power_supply/BAT0/current_now) $(cat /sys/class/power_supply/BAT0/voltage_now)"
  sleep 5
done | awk '{ s += $1 * $2 / 1e12 } END { printf "mean %.2f W over %d samples\n", s / NR, NR }'
```

S0ix residency, after opening the lid:

```sh
# Before closing the lid:
cat /sys/devices/system/cpu/cpuidle/low_power_idle_system_residency_us >"$XDG_RUNTIME_DIR/s0ix"
# After opening it:
hw=$(($(cat /sys/devices/system/cpu/cpuidle/low_power_idle_system_residency_us) - $(cat "$XDG_RUNTIME_DIR/s0ix")))
journalctl -k -b -o short-unix --no-pager | awk -v hw="$hw" '
  /PM: suspend entry/ { e = $1 } /PM: suspend exit/ { x = $1 }
  END { printf "suspended %.0f s, S0ix %.0f s (%.0f %%)\n", x - e, hw / 1e6, 100 * hw / 1e6 / (x - e) }'
```

(Not `/sys/power/suspend_stats/last_hw_sleep`: up to Linux 7.4 it wraps around after 71.6
minutes, so a longer suspend looks far worse than it was; fixed by `a3418c3f` for 7.5.)

Suspend drain overnight:

```sh
# Before closing the lid:
echo "$(date +%s) $(cat /sys/class/power_supply/BAT0/charge_now)" >"$XDG_RUNTIME_DIR/drain-start"
# After opening it:
read -r t0 c0 <"$XDG_RUNTIME_DIR/drain-start"
awk -v t0="$t0" -v c0="$c0" -v t1="$(date +%s)" \
  -v c1="$(cat /sys/class/power_supply/BAT0/charge_now)" \
  -v full="$(cat /sys/class/power_supply/BAT0/charge_full)" \
  'BEGIN { h = (t1 - t0) / 3600; printf "%.1f h, %.2f %% of full charge per hour\n", h, 100 * (c0 - c1) / full / h }'
```

Sustained power limit per profile (no root needed); under load, `turbostat --show
PkgWatt,PkgTmp` (root) shows what the package actually draws. Without thermald every
profile read PL1 20 W (MMIO) and 70 W (MSR), so the lower one applied:

```sh
for p in power-saver balanced performance; do
  powerprofilesctl set "$p"; sleep 2
  echo "$p: PL1 $(($(cat /sys/class/powercap/intel-rapl-mmio:0/constraint_0_power_limit_uw) / 1000000)) W"
done
powerprofilesctl set balanced
```

Sustained all-core frequency and temperature (no root needed; the fans spin up). Without
thermald, both Balanced and Performance settled at 1.24-1.35 GHz and 56-58 °C after the
first 10 s of boost (2026-12-15):

```sh
pkg=$(grep -l x86_pkg_temp /sys/class/thermal/thermal_zone*/type); pkg=${pkg%/type}
for _ in $(seq "$(nproc)"); do (while :; do :; done) & done
for t in 15 30 45 60 75 90 105 120; do
  sleep 15
  awk -v t="$t" '{s += $1; n++} END {printf "%3d s: %.0f MHz, ", t, s / n / 1000}' \
    /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq
  echo "$(($(cat "$pkg/temp") / 1000)) C"
done
kill $(jobs -p)
```
