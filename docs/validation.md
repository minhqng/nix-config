# Validation

## Automated checks

`nix flake check` runs everything below (`-L` for logs). Individual checks:
`nix build .#checks.x86_64-linux.<name> -L`.

| Check | What it proves |
|---|---|
| `toplevel` | The complete system and Home Manager configuration evaluates and builds: all options exist, the niri config passes `niri validate`, the fontconfig fallback is valid XML, local packages build (Lotus 7.1.0 runs its 61 upstream tests) |
| `lint` | nixfmt, statix, deadnix, shellcheck (all shell scripts), actionlint (workflows) |
| `fonts` | 31 characters across scripts resolve to the intended family through the built system's real `/etc/fonts` (Inter for Vietnamese, Noto per script, regional CJK by language, Plangothic for CJK Ext. C-I, Last Resort only where nothing else exists) |
| `policy` | Every default application is installed; Brave Origin is the default browser; niri is the only session; no competing notification, polkit, network or idle agents (autostart resolved with XDG precedence); portal routing; Dux admin policy keys; PAM order (fingerprint first for sudo/polkit, never for login, greeter or lock password); no sshd; managed niri config; well-formed XDG user dirs; only free font packages |
| `tools` | `import-windows-fonts`: copies (following symlinks) as regular files, skips non-fonts, idempotent, `--list`, `--remove` |
| `desktop` | QEMU VM with the real modules: boots to the Dux Greeter, signs in by keyboard (GNOME keyring unlocked by the password), then checks Dux Shell, Files and Calendar services, notifications served by the shell, the ScreenCast/Screenshot/FileChooser/Settings/Inhibit portals and the Dux Files portal backend, Fcitx5 with the Lotus engine, a Ghostty window, wl-mirror capturing a niri output, `display-mode` mode switching and its unplug guard, and no failed system or user units. Screenshots are kept in the result |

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

## Hardware checklist (after the first boot)

Things a VM cannot show. Tick them once; repeat the relevant ones after kernel or Mesa
updates.

**Boot and display**
- [ ] Dell logo → Plymouth → Dux Greeter without flicker; `uname -r` is the latest stable series
- [ ] Internal panel at 3072×1920 with sensible scale; text crisp in GTK, Qt, Brave, VS Code, XWayland (Zoom)
- [ ] `vainfo` reports the iHD driver; a 4K YouTube video plays with low CPU in Brave (`brave://gpu`: video decode hardware accelerated)
- [ ] Brightness keys and OSD; external monitor brightness via DDC/CI
- [ ] Windows starts from F12 (one-time boot menu) and, after adding the reboot target, from the power menu ("Reboot to Windows Boot Manager"); the next boot returns to NixOS

**Presentations (HDMI)**
- [ ] Plugging HDMI enables the display at its native mode, extended to the right
- [ ] `Super+P` → Mirror: projector shows the panel, both at native resolution, pointer visible, video smooth
- [ ] `Super+P` → External only / Laptop only / Extend each work
- [ ] Unplug while mirroring or in External only → the panel comes back within ~2 s
- [ ] HDMI audio selectable in the control centre
- [ ] Lid closed with HDMI connected keeps running; lid closed without → suspends

**Meetings**
- [ ] Google Meet in Brave and Firefox: share entire screen, a window, a tab; notifications not visible to others
- [ ] Zoom: PipeWire screen sharing (after the one-time setting), camera, microphone, speaker
- [ ] Dynamic cast target: `Super+Alt+C` / `Super+Alt+Shift+C` switch what is shared
- [ ] Screen does not blank during a call or video

**Input**
- [ ] Vietnamese (Telex) with `Ctrl+Space` in Brave, Firefox, VS Code, Ghostty, Text Editor, ONLYOFFICE, Zoom chat
- [ ] Touchpad: tap, natural scrolling, two-finger scroll, three-finger swipes; disable-while-typing
- [ ] Media, volume, mic-mute and keyboard-backlight keys

**Authentication**
- [ ] `fprintd-enroll`; then `sudo true`, an admin prompt (e.g. Printers) and the lock screen accept the finger
- [ ] After login, Brave / VS Code / Zoom never ask to unlock the keyring

**Power**
- [ ] Lid close → lock + suspend; resume restores Wi-Fi, Bluetooth audio and displays
- [ ] Power profiles change `/sys/firmware/acpi/platform_profile`
- [ ] Battery charge limit (Dux Settings → Battery) sets `charge_control_end_threshold`
- [ ] Idle on battery: screen off + lock at 5 min, suspend at 15 min

**Devices and connectivity**
- [ ] Wi-Fi (WPA2/WPA3, enterprise if used), VPN import (.ovpn / OpenConnect), Bluetooth headset (A2DP + microphone)
- [ ] Network printer found and prints; USB printer (IPP-over-USB) if available
- [ ] Scanner found in Document Scanner
- [ ] USB drive and phone (MTP) mount in Dux Files; Thunderbolt dock authorized
- [ ] `fwupdmgr get-devices` lists the system firmware

**Apps and data**
- [ ] `import-windows-fonts --from-windows` imports; ONLYOFFICE lists the Windows fonts
- [ ] `podman run --rm quay.io/podman/hello`, `docker run --rm hello-world`; Podman Desktop connects
- [ ] `/.snapshots` has hourly `home.*` snapshots after a couple of hours
- [ ] (When enabled) `sudo restic-offsite snapshots` lists a backup after the first daily run
