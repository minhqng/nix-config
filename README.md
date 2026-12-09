# nix-config

Declarative NixOS workstation for a Dell Inspiron 16 Plus 7620 (Core i7-12700H, Iris Xe,
3072×1920 panel, 40 GiB RAM), dual-booting with Windows 11.

The desktop is **[Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell) on
[niri](https://github.com/YaLTeR/niri)** with the official Dux applications (Greeter,
Files, Search, Calendar), and nothing else: no second desktop environment, and exactly one
owner for each session service. It tracks **nixos-unstable** with the **newest stable
kernel**, and every change is a reviewable commit with a bootable rollback.

| Area | What you get |
|---|---|
| Session | Dux Greeter → niri → Dux Shell: bar, launcher, notifications, control centre, lock screen, idle and power policy, polkit and network agents, clipboard, night light, wallpaper-based theming |
| Files | Dux Files (also the portal file chooser and archive handler), Dux Search index |
| Apps | Brave Origin (default browser), Firefox, VS Code, Ghostty, Zoom, ONLYOFFICE, Podman Desktop, GNOME-class viewers and utilities |
| Input | Fcitx5 + Lotus 7.1 (Vietnamese) over the Wayland input-method protocol, including XWayland, Zoom and ONLYOFFICE |
| Presentation | `Super+P`: mirror, extend, external-only, laptop-only; mirroring keeps both displays at native resolution |
| Meetings | Screen and window sharing through the ScreenCast portal (Brave, Firefox, Zoom), with dynamic cast targets |
| Hardware | Fingerprint (sudo, polkit, lock screen), Bluetooth, printing and scanning (IPP Everywhere, eSCL), Thunderbolt, fwupd, power profiles, charge limit, DDC/CI brightness |
| Typography | Inter, Noto (every script), CJK by region, Plangothic and Jigmo for CJK extensions, maths, symbols, Last Resort; local Windows fonts imported on demand, never committed |
| Containers | Rootless Podman (+ socket for Podman Desktop) and Docker (socket-activated) |
| Data safety | Hourly read-only `/home` snapshots (btrbk), optional encrypted off-device backups (restic), 20 boot generations |

## Layout

```
flake.nix                    inputs (nixos-unstable, Home Manager, nix-index-database), outputs
hosts/inspiron-7620/         machine facts: generated hardware config, disk layout, user identity
modules/nixos/               system modules: core/ hardware/ desktop/ services/
modules/home/                Home Manager modules: desktop/ apps/ shell/ (+ seed.nix)
home/minhqng/                the user's Home Manager entry point
pkgs/                        local packages: display-mode, import-windows-fonts,
                             fontconfig-fallback, nm-connection-editor, fcitx5-lotus 7.1
tests/                       flake checks: lint, fonts, policy, tools, desktop VM test
docs/                        architecture, installation, operations
```

## Everyday commands

```sh
nh os switch                 # build, show the diff, activate (or: nh os boot)
nh os switch --update        # update all inputs first
nix flake check              # every check, including the desktop VM test (~5 min)
nix fmt                      # format
nix develop                  # linters, nvd, nix-diff, mcp-nixos
```

## Documentation

- [Architecture](docs/architecture.md): design principles, ownership, module map
- [Installation](docs/install.md): from a fresh "No desktop" install to this desktop
- [Desktop guide](docs/desktop.md): key bindings, meetings, input method, devices
- [Presentations and displays](docs/presentation.md)
- [Fonts](docs/fonts.md): coverage, fallback order, importing Windows fonts
- [Updates](docs/updates.md): controlled updates, review, rollback
- [Backup and recovery](docs/backup-and-recovery.md): snapshots, restic, disaster recovery
- [Validation](docs/validation.md): automated checks and the hardware checklist

Rules for automated agents working in this repository are in [AGENTS.md](AGENTS.md).
