# Validation

## Automated checks

`nix flake check` runs everything below (`-L` for logs). Individual checks:
`nix build .#checks.x86_64-linux.<name> -L`. CI runs all of them, the VM tests with KVM, for
every push to `main` and every pull request that changes more than Markdown, and for the weekly
input update, which reaches `main` only when they pass (docs/updates.md).

| Check | What it proves |
|---|---|
| `toplevel` | The complete system and Home Manager configuration evaluates and builds: all options exist, the niri config passes `niri validate`, the fontconfig fallback is valid XML, local packages build (Lotus runs its upstream tests) |
| `lint` | nixfmt, statix, deadnix, shellcheck (all shell scripts), actionlint (workflows); no key is bound twice in `niri.kdl`, and every key in the docs' key tables is bound (`tests/keymap-check.py`); the copied nixpkgs files of the Dux backport are format-checked only, like the generated hardware configuration |
| `fonts` | 31 characters across scripts resolve to the intended family through the built system's real `/etc/fonts` (Inter for Vietnamese, Noto per script, regional CJK by language, Plangothic for CJK Ext. C-I, Last Resort only where nothing else exists) |
| `policy` | Every default application is installed; every visible launcher entry starts a program that exists; nothing starts Docker by itself; `sudo` waits at most ten seconds for a finger; Brave Origin is the default browser; Dux Edit is the default text editor; no Quickshell, fcitx5-configtool or GNOME Text Editor in the closure; niri is the only session; no competing notification, polkit, network or idle agents (autostart resolved with XDG precedence); portal routing; Dux admin policy; PAM order (fingerprint first for sudo/polkit, never for login, greeter or lock password); no sshd; managed niri config; well-formed XDG user dirs; only free font packages; no second tool for a job that one here already does |
| `tools` | `import-windows-fonts`: copies (following symlinks) as regular files, skips non-fonts, idempotent, `--list`, `--remove`. `touchpad-gestures`: 17 touches as the kernel reports them, among them a resting thumb, bouncing fingers and five fingers. `showcase`: its windows stand apart on six sizes of screen, to either side, none smaller than Ghostty allows, and leave room for the wallpaper; against a stand-in for niri it opens at once on seven screens, at five scales and under bars of three heights; niri's rules for their shapes name windows that exist; the programs that need no more than a terminal run (the others in `desktop`). `terminal-power`: the trail goes off on battery and comes back. The interactive shell with the user's files: reports the exit status of a command to Ghostty, keeps history at once, completes without regard to capitals |
| `theme` | Mineral Jade legibility (WCAG 2.x): body text ≥ 7:1 on every surface, secondary/muted text, accents used as text and ANSI colours ≥ 4.5:1, text on accent fills and containers, strong outlines ≥ 3:1, in dark and light |
| `desktop` | QEMU VM with the real modules: boots to the Dux Greeter, signs in by keyboard (GNOME keyring unlocked by the password), then checks the Dux Shell and Files services, that an empty calendar opens but does not run from login, notifications served by the shell's interface process (`dms qs`, dux-qt-runtime), bar pop-outs covered by the screencast blanking rule, the Dux Icons pack built from the theme and set for GTK, the ScreenCast/Screenshot/FileChooser/Settings/Inhibit portals and the Dux Files portal backend, Fcitx5 with German (US) + Lotus as written by the profile sync, a Ghostty window into which real Right Alt key presses type `äöüßÄ€` and a Compose sequence types `„` (through niri, fcitx5's de(us) key state and text-input-v3), wl-mirror capturing a niri output, `display-mode` with its guard, lock, menu and Do Not Disturb, the Dux IPC functions and commands behind every key, the administrator prompt, a recording that cannot start and says so, mpv on the media keys' bus, light and dark in the terminal's programs, a terminal at rest that is not drawn again and again, the wallpaper shown by `wallpaper-preload` from the start of the session and handed over to Dux Shell's own (swaybg gone), copied text that outlives its app, what opens mail links, LaTeX, notebooks and Matroska files, that the kernel has the congestion control that is set, the showcase, whose windows have their sizes and shapes on a slow machine too, and nothing left of it afterwards, and no failed system or user units. Screenshots are kept in the result |
| `interaction` | The same VM and session, used: real key presses, pointer movements and a USB stick (QEMU), and real touches (a uinput touchpad with this pad's size). Apps open filling the screen, while dialogs, tools and the windows of browser extensions float (by the names Brave and Firefox give them); every window key (halves, thirds, swap, fill, shrink, hide, arrange, moving a small window); two halves that stay together, also swapped or taken apart with the mouse, fill when one closes or leaves, and take in the next app; two monitors: sending a half away, going there, `Alt+Tab` across, unplugging one; the presentation mirror that does not keep the keyboard; three- and four-finger gestures, one of them climbing; the capture key with its toolbar (an area, the screen), text recognition in English and Vietnamese, recording an area of a still screen with sound and right colours, Do Not Disturb meanwhile, one press too many at the end, a recorder that is killed; an emoji by its Vietnamese name into a terminal; a stick with a Vietnamese name that is announced and mounted only when opened, in Dux Files; `Super+B`; `Super+L` and unlocking. `Super+Alt+F` opens the showcase, on a workspace of its own even when one leaves while it opens, and ends it. The user can read the touchpad's event device and no other, and of a keyboard only the interface that VIA configures it through (three virtual HID devices) |
| `splash` | QEMU VM with the panel's 3072x1920: the boot splash's logo sits exactly where a centred frame puts it (measured on screenshots, glitched frames skipped), and still does on both displays after a second, wider (3440x1440) GPU appears while it runs, as i915 and the external display do a moment after Plymouth starts on the laptop. The package's own script fails this (184 px to the left) |

The VM renders in software (no virgl in the build sandbox), so it proves integration, not
GPU paths; the test sets Mesa's software path for that reason only. A fault in the use of GPU
memory, for example, does not show in it.

Also run before committing: `nix develop -c gitleaks git --redact .` (secret scan of the
whole history).

## Reference values

What this laptop measured when it was well, to compare a new measurement with after an update of
the BIOS, the kernel, Mesa or niri. The commands are under "Power measurements"; for the boot it is
`systemd-analyze`, for the memory `free -m`, for the battery
`cat /sys/class/power_supply/BAT0/{charge_full,charge_full_design,voltage_now}`, and for the SSD
`sudo smartctl -a /dev/nvme0n1`. Earlier measurements are in this file's Git history.

| What | Value | Measured |
|---|---|---|
| Boot | 14.3 to 15.6 s in 28 of 35 boots: firmware 5.6-6.1, loader 3.4 (two of them the menu), kernel 0.8, initrd 2.2-3.1, userspace 2.1-3.2. A slower one now and then means nothing: the firmware took 7, 7, 9 and 18 s in four boots, and userspace 4 to 7.5 s in three, while timers caught up | 10-24 December 2026, BIOS 1.39.0 |
| Boot, with mounts that do not wait and a smaller initrd | 14.2 and 14.3 s: firmware 5.7, loader 3.2, kernel 0.8, initrd 2.3-2.4, userspace 2.2; `/boot` and `/home` mounted 3.6 s after the kernel's start instead of 4.3-4.5 | 25 December 2026, BIOS 1.41.0 |
| Memory after login, one terminal open | 3.5 GB "used" (the total less what is available): 0.9 that the kernel keeps free, 0.9 of the kernel and its drivers, 1.0 of graphics buffers and files in `/run/user` (0.37 for a terminal with the cursor trail), 0.7 of programs. It was 4.4 with twice the reserve and the empty calendar | 25 December 2026 |
| Boot after a BIOS update | 10.0 s in the firmware the first time, 5.7 s the second | 24-25 December 2026, BIOS 1.41.0 |
| All cores busy, mains, Balanced | 56 W and 2.7 GHz at 92 °C for a minute and a half, the processor throttling itself; then 45 W, 2.4 GHz and 80 °C without throttling. Busy graphics come out of the same watts: with 3 to 4 W for them it was 2.6 and 2.2-2.3 GHz | 24-25 December 2026, BIOS 1.41.0; the same on 15 December with 1.39.0 |
| The same, Performance, started warm 40 s after a run in Balanced, graphics busy | About 70 W and 100 °C for the first 20 s; then 50 W and 2.4 GHz at 85 °C | 24 December 2026, BIOS 1.41.0 |
| PL1 (`intel-rapl-mmio:0`) | 53 W at rest in Balanced; under a long load 45 W (Balanced) or 50 W (Performance). 20 W in every profile means that thermald does not run | as above |
| Processor package, idle, mains, panel only, a terminal in focus | About 7 W in three quiet five-second samples (5.7 to 7.5); 9.8 and 11.7 in two others, with the processor busier | as above; replace it with an average over several minutes |
| Suspend | 4127 of 4132 s in S0ix (idle suspend, lid open, on mains) | 14 December 2026, BIOS 1.39.0; not repeated with 1.41.0 |
| Battery | 5.64 of 7.39 Ah, 76 % of its design capacity, resting at 12.1 V. That is below a full charge for its cells, so it may be the ceiling of the Adaptive charge mode and not wear | 24 December 2026 |
| SSD | 1 % worn, no media errors | 24 December 2026 |
| Wi-Fi at home (5 GHz, 160 MHz, one access point, -66 to -68 dBm), on battery | 223 Mbit/s down and 206 to 223 up with four connections. A ping takes 1.5 ms to the router and 27 ms to 1.1.1.1 | 1 January 2027 |
| The same during a scan | 30 to 115 ms to the router, for two to six seconds | as above |
| Scans while connected | Before the change GeoClue's every five minutes, and wpa_supplicant's, with NetworkManager's -70 dBm, every 32 s (15 in eight minutes) at a median of -69 dBm, though none in ten minutes at -66 to -68. Since then one in ten minutes, when a program first asked for the position, at the same median of -69 dBm | as above |
| One upload of 60 MB to a server nearby | BBR: 136 to 180 Mbit/s, median 173. CUBIC: 135 to 192, median 185. The median ping to 1.1.1.1 meanwhile is 33 ms with BBR and 39 with CUBIC | as above, twelve uploads each |
| One upload to Frankfurt or Los Angeles (170 to 240 ms away) | Stuck at 5 to 31 Mbit/s in 10 of 66 with CUBIC and in none of 48 with BBR; otherwise both bring 20 MB there in 3 s. With a scan at the start CUBIC stopped speeding up early in 4 of 4, BBR in none | as above |
| 100 MB to Frankfurt, BBR | With the kernel's largest send buffer (4 MiB) 89 Mbit/s in the afternoon and 75 in the evening, half of the time waiting for room in it; with 8 MiB 96 in the afternoon, with this configuration's 16 MiB 80 in the evening, without waiting | as above, three or four uploads each |
| Two VMs with the same kernel, 200 ms and 250 Mbit/s apart (netem), 9 s | The kernel's settings 93 Mbit/s, and 10 when the delay is 60 ms longer for half a second at the start, as during a scan; this configuration 114 and 124 | as above |
| VMs with simulated radios (mac80211_hwsim) | At -75 dBm nixpkgs' NetworkManager has a scan started at once and this one does not; at -85 dBm both do | as above |

## Hardware checklist

Things a VM cannot show. Go through the ones that a change can affect: a new kernel, Mesa, niri or
Dux, a BIOS update, or a change of the setting itself.

Seen working on this laptop in December 2026: all four speakers, thermald, the iHD driver, the panel
beside the external monitor, both at their native modes, its HDMI audio outputs, Wi-Fi, the Bluetooth
keyboard, the keyring unlocked by signing in, mpv on the media keys' bus, `fwupdmgr get-devices`, a
recording through the dialog, the mirror's restart after a crash, the external display back in its
place after External only → Mirror → Extend, S0ix during an idle suspend, hourly snapshots, the
imported Windows fonts.
Not seen so far (25 December 2026): a suspend by closing the lid, a night or any long use on
battery, a Zoom meeting's window (its rule goes by the title), *Record: Area* and *Record: Screen* in
the real session and the microphone in them, the four-finger gestures on this pad, a Wi-Fi network
with a sign-in page, the Gmail window for a mail link, LocalSend with a phone, a keyboard with VIA.
For the other items there is no record here.

**Appearance**
- Bar, launcher, control centre and notifications translucent over a frosted wallpaper; Ghostty translucent and blurred with rounded corners
- After signing in, the wallpaper appears at once (no grey screen), and the bar follows on top of it
- Light/dark toggle in Dux switches GTK, Qt, Ghostty and VS Code together
- Ghostty: bar cursor; a short jade trail when the cursor jumps; `fastfetch`: the carved-jade logomark centred beside the text, undistorted
- Boot splash: the author's colours on pure black, the NixOS logo with a light running round it, opening with a glitch burst and repeating it every 3.8 s, centred and crisp on the panel, with and without the external display connected

**Boot and display**
- Dell logo → boot menu for two seconds → nixos-chase-glitch splash → Dux Greeter. `systemd-analyze` reports the loader at 3.5 s at most (two of them the menu, the rest reads kernel and initrd through the firmware), kernel + initrd at most 4 s and `graphical.target` at most 3 s into userspace. There is no `/sys/firmware/efi/efivars/LoaderConfigTimeout-*` (else `sudo bootctl set-timeout ""`), because it would win over `boot.loader.timeout`. `uname -r` is the latest stable series
- A key pressed while the boot menu is shown stops the clock, and an older generation starts from it
- With an external display connected, the function row's display-switch key (if the keyboard has one) opens the `display-mode` menu once; it may arrive as `XF86Display` or as `Super+P`, and both are bound
- Plugging or unplugging a display does not open the `display-mode` menu by itself (the keyboard, "Video Bus" and "Dell WMI hotkeys" all report the display-switch key, and ACPI firmware can send it on hot-plug)
- Internal panel at 3072×1920 with sensible scale; text crisp in GTK, Qt, Brave, VS Code, XWayland (Zoom)
- `vainfo` reports the iHD driver; a 4K YouTube video plays with low CPU in Brave (`brave://gpu`: video decode hardware accelerated)
- Brightness keys and OSD; external monitor brightness via DDC/CI
- Windows starts from F12 (one-time boot menu) and from the power menu ("Reboot to Windows Boot Manager"); the next boot returns to NixOS

**Presentations (HDMI)**
- Plugging HDMI enables the display at its native mode, extended to the right
- `Super+P` → Mirror: projector shows the panel, both at native resolution, pointer visible, video smooth
- `Super+P` → External only / Laptop only / Extend each work
- Unplug while mirroring or in External only → the panel comes back within ~2 s
- While mirroring, `notify-send test` shows no popup on either screen (the bar shows Do Not Disturb); after **Extend** Do Not Disturb is off again, and stays on if it was on before mirroring
- While mirroring, Passwords and Keys (Seahorse) is a black box on the projector and normal on the panel
- While mirroring, `Super+Ctrl+←` / `Super+Ctrl+→` stay on the panel: the projector's mirror window never takes the focus
- Signing out while mirroring, then back in: within a minute of signing in, Do Not Disturb is off again (or back at the deadline set before mirroring)
- While mirroring, `pkill -KILL -x wl-mirror` (a crash): the projector shows the mirror again within about 5 s and Do Not Disturb stays on. Three times within 30 s: the third time the guard switches to Extend with a "Mirroring stopped" notification, and Do Not Disturb ends. A plain `pkill` sends SIGTERM, which systemd counts as a clean stop, so the guard switches to Extend at once
- External only → Mirror → Extend: the external display is back where `~/.config/niri/dms/outputs.kdl` puts it
- HDMI audio selectable in the control centre
- Lid closed with HDMI connected keeps running; lid closed without → suspends

**Meetings**
- Google Meet in Brave and Firefox: share entire screen, a window, a tab; notifications not visible to others
- Zoom: PipeWire screen sharing (after the one-time setting), camera, microphone, speaker
- Dynamic cast target: `Super+Alt+W` / `Super+Alt+M` switch what is shared, `Super+Alt+C` clears it
- Screen does not blank during a call or video

**Windows and capture**
- Unlocking Bitwarden in Brave opens a small window in the middle of the screen, not beside the browser
- Brave, VS Code, ONLYOFFICE, Dux Files, Ghostty and a Zoom meeting open filling the screen (Zoom's main window floats); `Super+←`, `Super+→`, `Super+↑`, `Super+↓` place them without visible jumps, on the panel and on the external monitor
- `Super+Shift+S`: the toolbar is on the monitor in use; *Draw*, *Scroll*, *Text* (a paragraph in English, Vietnamese and German) and *Colour* work
- *Record: Area* around a playing video with sound, speaking meanwhile: `intel_gpu_top` shows the Video engine busy, both sounds are in the file and in step with the picture, and the colours match the screen. The same with a slide that stands still: its picture is there from the start
- `Super+.`, *trai tim*, `Enter` puts a heart into Brave, VS Code, Ghostty and Zoom's chat
- `Super+Alt+F`: the terminals open in both light and dark mode, on the panel and on the external monitor, leave the wallpaper's subject free, and the same key ends them; with music playing the waves follow it

**Screen recording**
- The first `Super+Alt+V` opens the picker; choose the panel and tick *Remember*. While recording, the bar shows the screen-share indicator and Do Not Disturb; `niri msg casts` lists a `PipeWire` cast
- `intel_gpu_top` shows the Video engine busy while recording, and the CPU stays low
- A `notify-send -u critical test` during the recording shows on the panel and is a black box in the video; so are clipboard history (`Super+V`, and the bar's clipboard pop-out), Seahorse and an administrator prompt (e.g. Printers → unlock)
- `Super+Alt+V` again saves a playable file: `ffprobe` shows h264 and aac and the right duration; the notification centre's *Open* plays it
- The next `Super+Alt+V` starts without the picker; *Screen Recording: Choose Source* asks again
- Pressing `Super+Alt+V` while the picker is open closes it at once and saves nothing; so does *Cancel*
- `XF86AudioMicMute` silences the microphone in the recording; logging out while recording leaves a playable file

**Input**
- Vietnamese (Telex) with `Ctrl+Space` in Brave, Firefox, VS Code, Ghostty, Dux Edit, ONLYOFFICE, Zoom chat
- German (US): `RAlt+a/o/u/s/e` → ä ö ü ß €, `RAlt+Shift+a` → Ä, in the same apps; under Lotus `RAlt` is plain Alt; Left Alt shortcuts unchanged
- ONLYOFFICE: a document in Aptos and one in Calibri show those fonts (not substitutes) in the font box
- Touchpad: tap, natural scrolling, two-finger scroll and pinch, three-finger swipes; disable-while-typing; pressing the lower right corner is a right click, as is a two-finger tap
- Touchpad, two fingers to the side in Brave go back and forward
- Touchpad, four fingers: left and right snap the window, also when the hand climbs, and leave the overview closed; up and down open and close the overview; a tap opens the notification centre; three fingers with the thumb resting, or the hand while typing, trigger none of them
- `powertop` shows no wake-ups from `touchpad-gestures` while nothing is on the pad, and none while one finger moves
- Media, volume, mic-mute and keyboard-backlight keys; play/pause and next reach mpv as well as Brave
- `Ctrl+;` in a GTK 4 text field (Papers' search) opens the emoji chooser, and fcitx5 shows no clipboard popup; after changing an option in Dux Settings → Input method, `~/.config/fcitx5/config` still lists `clipboard` under `[Behavior/DisabledAddons]`
- `Super+Alt+D` shows and hides the Do Not Disturb icon on the bar's control-centre button; `Super+Alt+P` and `Super+Alt+A` show the new power profile and audio output on screen; `Super+Alt+T` switches light and dark
- Two monitors in Extend: `Super+Shift+←/→` sends the window to the other one and `Super+Alt+←/→` moves the focus there; `Alt+Tab` lists the windows of both

**Authentication**
- `fprintd-enroll`; then `sudo true`, an admin prompt (e.g. Printers) and the lock screen accept the finger
- After login, Brave / VS Code / Zoom never ask to unlock the keyring
- `sudo -k; time sudo true` without touching the sensor asks for the password after ten seconds
- VS Code is signed in (once more if it asks) and `argv.json` says `gnome-libsecret`

**Power**
- For the suspend and idle items Keep Awake is off: `dms ipc call inhibit status`, `Super+Alt+I` switches it. While it is on, the idle timer does nothing, and with *Stay awake with the lid closed* closing the lid only locks
- Lid close → lock + suspend. On opening, without touching anything: the lock screen within 3 s, Wi-Fi within 10 s, the Bluetooth keyboard within 5 s, displays restored; `/sys/power/suspend_stats/fail` stays 0
- Idle power on battery (panel at 40 %, Wi-Fi and Bluetooth on, no browser), averaged over 3 minutes: at most 7 W (good: 6 W; investigate above 9 W)
- A lid-closed suspend of 30 min or more spends at least 90 % of the time in S0ix; overnight on battery the charge drops by at most 1 % of full charge per hour (target 0.5 %/h; about 2 %/h means S0ix was not reached)
- Thermal headroom with thermald: `systemctl status thermald` shows the adaptive policy running without errors; on AC in Balanced, under a 2-minute all-core load (command below), the mean core frequency is about 2.7 GHz after a minute and 2.4 GHz after two (1.3 GHz means that thermald does not run), the package stays below 95 °C, and `intel-rapl-mmio:0` PL1 reads more than 20 W. Idle power on battery does not get worse. If any fails, set `services.thermald.enable = false` (platform.nix) and reboot: the limits that it has set stay until then
- Power profiles change `/sys/firmware/acpi/platform_profile`
- Battery charge mode: `echo Standard | sudo tee /sys/class/power_supply/BAT0/charge_types` moves the brackets to Standard, and the mode survives a reboot (set it back afterwards)
- Idle on battery: lock and screen off at 5 min, suspend 15 min after the lock
- Idle on AC: lock at 10 min, screen off 15 s later, suspend 20 min after the lock
- Locked for ten minutes with the displays off: `systemctl --user show -P MemoryCurrent dms.service niri.service` is about what it was before
- Unplugging the charger with a terminal open: `~/.config/ghostty/power.conf` appears and the cursor jumps without a trail; it returns with the charger

**Devices and connectivity**
- Wi-Fi (WPA2/WPA3, enterprise if used), VPN import (.ovpn / OpenConnect), Bluetooth headset (A2DP + microphone)
- Network printer found and prints; USB printer (IPP-over-USB) if available
- Scanner found in Document Scanner
- Speakers: `journalctl -k -b | grep 'picked fixup'` ends in `for alias SSID 1028:0b71` (`(pin match)` means that the alias did not apply), `/sys/class/sound/hwC0D0/driver_pin_configs` lists `0x17 0x90170150`, and `amixer -c0 scontrols` lists `Bass Speaker`. Covering the grilles on the underside does not silence the sound, because the top speakers play too (upstream notes a delay of about 0.5 s before they start). The headset microphone, headphones and HDMI audio still work
- A USB drive shows a notification whose *Open* opens it in Dux Files; plugged in on the lock screen, it is not mounted (`findmnt`). A phone (MTP) mounts from the sidebar; Thunderbolt dock authorized
- `fwupdmgr get-devices` lists the system firmware
- A keyboard with VIA is found by its configurator in Brave; `getfacl /dev/hidraw*` lists the user on that interface only
- A Wi-Fi network with a sign-in page shows *Log in to network*
- A mail address clicked in a page or a PDF opens a new message to it in Gmail
- LocalSend finds the phone in the same network, and a file arrives in both directions
- On Wi-Fi, with the Wi-Fi panel closed, `iw event -T` shows no `scan started` for ten minutes (GeoClue scans once an hour), also where `iw dev wlp0s20f3 link` says -75 dBm; `ss -tin` says `bbr` for the connections
- In another place the shell's weather is that place's within minutes of joining a network there (not after a rebuild that restarted GeoClue: the shell connects to it once, when it starts)

**Apps and data**
- `import-windows-fonts --from-windows` imports; ONLYOFFICE lists the Windows fonts
- `podman run --rm quay.io/podman/hello`, `docker run --rm hello-world`; Podman Desktop connects
- `/.snapshots` has hourly `home.*` snapshots after a couple of hours
- (When enabled) `sudo restic-offsite snapshots` lists a backup after the first daily run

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

On mains the battery says nothing, but the processor does (root; close what works in the
background, and do not touch anything meanwhile):

```sh
sudo turbostat --quiet --Summary --interval 60 --num_iterations 5 --show PkgWatt,GFXWatt,Pkg%pc8,Pk%pc10
```

Sustained power limit per profile (no root needed). thermald looks at the profile every four
seconds, so the loop waits for it; 20 W in every profile means that thermald does not run. Under
load, `turbostat --show PkgWatt,PkgTmp` (root) shows what the package actually draws:

```sh
for p in power-saver balanced performance; do
  powerprofilesctl set "$p"; sleep 10
  echo "$p: PL1 $(($(cat /sys/class/powercap/intel-rapl-mmio:0/constraint_0_power_limit_uw) / 1000000)) W"
done
powerprofilesctl set balanced
```

Sustained all-core frequency and temperature (no root needed; the fans spin up; the reference values
have one figure for the first minute and a half and one for the time after it):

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

## Known harmless messages

These come with every boot, or with the event named, and need no change. Anything else that
`journalctl -b -p err` shows deserves a look.

- `dbus-broker-launch`: *Ignoring duplicate name … in service file …*, about 150 lines from the
  system bus, the greeter's and the session's. NixOS names both the packages and the system profile
  that contains them, and a session bus reads `XDG_DATA_DIRS` as well. The first copy wins.
- `cupsd`: *Unable to change ownership of "/etc/cups" - Bad file descriptor*, three lines. On NixOS
  these paths are links, and cupsd cannot change the owner through one.
- `bluetoothd`: *BAP requires ISO Socket which is not enabled* and *bap: Operation not supported (95)*
  at the start (Bluetooth LE audio, which ordinary headsets do not use); *RAP unable to attach* and
  *rap profile accept failed* when the Bluetooth keyboard connects (distance measuring, which it does
  not need).
- `kernel`, after a suspend: *spd5118 12-0050: PM: failed to resume async: error -6* with one or two
  more lines of the same device, because the memory's temperature sensor does not answer on waking up;
  about every second time also *i2c_hid_get_input: incomplete report* from the touchpad.
- `kernel`: *ucsi_acpi USBC000:00: UCSI_GET_PDOS failed (-5)*, *unknown error 0* or *PPM init
  failed*. The USB-C firmware does not answer a query.
- `greetd`: *gkr-pam: unable to locate daemon control file*. The keyring's daemon starts a moment
  later, and the password unlocks it all the same.
- At shutdown: *Activation request for … failed* and *watchdog0: watchdog did not stop!*.

Two are warnings, not errors: `thermald`'s *Unable to find a zone for SSD1* and *SSD2* (Dell's table
names two sensors that Linux does not show), and the kernel's *Core temperature is above threshold,
cpu clock is throttled* under full load (normal for the first minute and a half; after that the
processor keeps to its limit of 45 W).
