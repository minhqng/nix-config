# nix-config

Declarative NixOS workstation for a Dell Inspiron 16 Plus 7620 (Core i7-12700H, Iris Xe,
3072×1920 panel, 40 GiB RAM), dual-booting with Windows 11.

The desktop is **[Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell) on
[niri](https://github.com/YaLTeR/niri)** with the official Dux applications of release 2.2
(Greeter, Files, Search, Calendar, Edit, Icons), and nothing else: no second desktop
environment, and exactly one owner for each session service. It tracks **nixos-unstable**
with the **newest stable kernel**, and every change is a reviewable commit with a bootable
rollback.

| Area | What you get |
|---|---|
| Session | Dux Greeter → niri → Dux Shell: bar, launcher, notifications, control centre, lock screen, idle and power policy, polkit and network agents, clipboard, night light |
| Look | Mineral Jade (dark graphite, jade, sage, champagne; porcelain light mode) across the shell, GTK, Qt, Fcitx5, niri, Ghostty, VS Code and the console; translucent shell and terminal (76–84% opaque) over niri blur; contrast-checked palette |
| Windows | Apps fill the screen; halves, fill, smaller and hide on the arrow keys as on Windows and GNOME, on niri's scrolling workspaces; three- and four-finger touchpad gestures |
| Capture | `Super+Shift+S`: screenshot, drawing, long pages, text recognition, colour picker and recording of an area, a monitor or a window |
| Files | Dux Files (also the portal file chooser and archive handler), Dux Search index |
| Apps | Brave Origin (default browser), Firefox, VS Code, Ghostty, Dux Edit (text), Zoom, ONLYOFFICE, Podman Desktop, GNOME-class viewers and utilities |
| Language and input | English UI (en_GB dates, units, A4); Fcitx5: German (US layout, ä ö ü ß € on Right Alt) and Lotus 7.1 (Vietnamese) over the Wayland input-method protocol, including XWayland, Zoom and ONLYOFFICE |
| Terminal | Ghostty (translucent, bar cursor with a jade trail shader), Starship powerline prompt, fastfetch beside the NixOS logomark carved in jade |
| Showcase | `Super+Alt+F`: terminals of every shape on the wallpaper (capsules, a leaf, a bowl), with fastfetch, falling characters, an aquarium, a bonsai and a sea that the music moves |
| Presentation | `Super+P`: mirror, extend, external-only, laptop-only; mirroring keeps both displays at native resolution |
| Meetings | Screen and window sharing through the ScreenCast portal (Brave, Firefox, Zoom), with dynamic cast targets |
| Hardware | Fingerprint (sudo, polkit, lock screen), Bluetooth, printing and scanning (IPP Everywhere, eSCL), Thunderbolt, fwupd, power profiles, battery charge modes, DDC/CI brightness |
| Typography | Inter, Noto (every script), CJK by region, Plangothic and Jigmo for CJK extensions, maths, symbols, Last Resort; local Windows fonts imported on demand, never committed |
| Containers | Rootless Podman (+ socket for Podman Desktop) and Docker (socket-activated) |
| Data safety | Hourly read-only `/home` snapshots (btrbk), optional encrypted off-device backups (restic), 20 boot generations |

## Layout

```
flake.nix                    inputs (nixos-unstable, Home Manager, nix-index-database, nixos-chase splash source), outputs
hosts/inspiron-7620/         machine facts: generated hardware config, disk layout, user identity
modules/nixos/               system modules: core/ hardware/ desktop/ services/
modules/theme/               the Mineral Jade palette (single colour source)
modules/home/                Home Manager modules: desktop/ apps/ shell/ (+ seed.nix)
home/minhqng/                the user's Home Manager entry point
pkgs/                        local packages: window-snap, screen-capture, screen-record,
                             touchpad-gestures, emoji-picker, removable-drives, display-mode,
                             showcase, desktop-mode, terminal-power,
                             import-windows-fonts, fontconfig-fallback, nm-connection-editor,
                             fcitx5-lotus 7.1, claude-code (newer release manifest), dux/
tests/                       flake checks: lint, fonts, policy, tools, theme; desktop, interaction
                             and splash VM tests
docs/                        architecture, installation, operations
```

## Everyday commands

```sh
git pull --ff-only           # take main, with CI's weekly tested input update
nh os boot                   # build, show the diff, boot into it next (or: nh os switch)
nix flake check              # every check, including the VM tests (~5 min)
nix fmt                      # format
nix develop                  # linters, nvd, nix-diff, mcp-nixos
```

## Documentation

- [Architecture](docs/architecture.md): design principles, ownership, module map
- [Installation](docs/install.md): from a fresh "No desktop" install to this desktop
- [Desktop guide](docs/desktop.md): key bindings, meetings, input method, devices
- [Presentations and displays](docs/presentation.md)
- [Fonts](docs/fonts.md): coverage, fallback order, importing Windows fonts
- [Updates](docs/updates.md): weekly input updates tested and merged by CI, manual
  deployment, rollback
- [Backup and recovery](docs/backup-and-recovery.md): snapshots, restic, disaster recovery
- [Validation](docs/validation.md): automated checks and the hardware checklist

Rules for automated agents working in this repository are in [AGENTS.md](AGENTS.md).
