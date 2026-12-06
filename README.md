# Personal Nix Infrastructure

**Isolated Desktops. Unified State. Reproducible Infrastructure.**

Personal NixOS and Home Manager configurations for reproducible workstations, isolated desktop environments, and resilient system operations.

## Overview

This repository manages personal computing infrastructure using declarative NixOS modules, Home Manager integrated as a NixOS module, pinned Flake dependencies, and controlled system deployments.

The project prioritizes reproducibility, configuration isolation, operational reliability, and recoverability.

## Hosts

| Host | Platform | Role |
|---|---|---|
| `inspiron-7620` | Dell Inspiron 16 Plus 7620 (`x86_64-linux`) | Personal workstation |

## Architecture

- **Flake dependency graph**:
  - `nixpkgs`: pinned `nixos-unstable` channel in `flake.lock`.
  - `home-manager`: integrated natively via `inputs.home-manager.nixosModules.home-manager`, with `inputs.home-manager.inputs.nixpkgs.follows = "nixpkgs"`, `home-manager.useGlobalPkgs = true`, and `home-manager.useUserPackages = true`.
  - `treefmt-nix`: pinned formatter evaluation with `inputs.treefmt-nix.inputs.nixpkgs.follows = "nixpkgs"`.
- **Storage & boot**: Btrfs subvolumes (`/`, `/home`, `/nix`) with `compress=zstd:3`, `noatime`, and `discard=async`; ZRAM swap (`zstd`, 50%); independent Windows and NixOS EFI partitions; `systemd-boot` with 3-second timeout and `configurationLimit = 10` (automatic GC disabled during migration phases).
- **Unified user state**: One persistent user (`minhqng`, UID `1000`), shared Bash / Starship / Direnv (`nix-direnv`), Git XDG configuration, Ghostty terminal, Brave Origin, VS Code (settings kept mutable), and system-wide Fontconfig (`Inter`, `JetBrainsMono Nerd Font Mono`, `Noto Serif`, `Noto Sans`, `Noto CJK`, `Noto Color Emoji`, `Liberation`).
- **Shared authentication**: System-level GNOME Keyring (`services.gnome.gnome-keyring.enable`), D-Bus Secret Service (`org.freedesktop.secrets`), `gcr-ssh-agent`, `seahorse`, and `libsecret`.
- **Vietnamese input stack**: Shared `fcitx5` configuration with `fcitx5-lotus` (primary Telex / Unicode engine with `fcitx5-lotus-server@minhqng.service` + isolated `uinput_proxy` user for non-preedit `Uinput` modes) and `qt6Packages.fcitx5-unikey` (fallback).
- **Desktop isolation**: Desktop-specific services remain isolated in `profiles/desktop-gnome.nix` so future desktop profiles can coexist without duplicating user identity or state.

## Configuration Ownership

| Path | Ownership | Purpose |
|---|---|---|
| `flake.nix`, `flake.lock` | Flake root | Dependency pins, `nixosConfigurations.inspiron-7620`, `formatter`, `checks`, `devShells` |
| `hosts/inspiron-7620/` | Host composition | `default.nix` (host + active desktop profile), `common.nix` (shared host modules, `minhqng` user & HM mapping, `fcitx5-lotus-server@minhqng`), `hardware-configuration.nix` |
| `modules/nixos/` | System modules | Reusable infrastructure: `boot.nix`, `storage.nix`, `memory.nix`, `nix.nix`, `tools.nix`, `fonts.nix`, `keyring.nix`, `input-method.nix`, `home-manager.nix`, `hardware/` |
| `modules/home/` | User modules | Reusable Home Manager modules: `core.nix` (XDG + `TERMINAL`), `shell.nix` (Bash, Starship, Direnv), `git.nix`, `terminal.nix` (Ghostty), `applications.nix` (Brave Origin, VS Code) |
| `home/minhqng/default.nix` | User composition | Imports `modules/home/*` and sets `home.username`, `home.homeDirectory`, and `home.stateVersion = "26.11"` |
| `profiles/desktop-gnome.nix` | Desktop profile | Isolated GDM and GNOME desktop enablement |

## Roadmap

- [x] Bare-metal NixOS installation
- [x] Windows dual-boot validation
- [x] Storage optimization
- [x] Hardware baseline configuration
- [x] Flake-based deployment validation (`baseline-flake`)
- [x] NixOS unstable migration (`baseline-unstable`)
- [x] Home Manager integration (`baseline-home-manager`)
- [x] Unified user environment, shared Secret Service, and Fcitx5/Lotus Vietnamese input (`baseline-unified-home`)
- [ ] Full Noctalia ecosystem (Umbriel + Noctalia Shell + Luciole + greetd)
- [ ] GNOME non-inherited specialisation
- [ ] Secure Boot integration (Lanzaboote)
- [ ] Backup and disaster recovery (`btrbk` + Restic)
- [ ] Continuous integration

## Deployment

System changes follow a controlled workflow:

**Design → Implement → Build → Review → Boot → Validate → Promote**

Standard validation and build commands:

```bash
nix fmt -- --fail-on-change
nix flake check --no-build --no-update-lock-file
nix flake check --no-update-lock-file
nixos-rebuild build --flake .#inspiron-7620 --no-update-lock-file
```

Stage a validated clean Git commit as the next boot entry without disrupting the running session, then reboot:

```bash
nixos-rebuild boot --sudo \
  --flake /home/minhqng/Projects/nix-config#inspiron-7620 \
  --no-update-lock-file
systemctl reboot
```

### Rollback

At the `systemd-boot` menu (3-second timeout), select a known-good generation (e.g., Generation 6 `baseline-home-manager` or Generation 5 `baseline-unstable`), then optionally pin it as the next boot default via `/nix/var/nix/profiles/system-<N>-link/bin/switch-to-configuration boot`. NixOS generation rollback restores system units, packages, and environment variables, not mutable files under `/home/minhqng`.

## Requirements for Future Full NUN Integration

- **Keyring unlocking with `greetd`**: `modules/nixos/keyring.nix` is already decoupled from `profiles/desktop-gnome.nix`; verify PAM login keyring unlocking and `gcr-ssh-agent` startup through `greetd` / Noctalia Greeter.
- **Wayland input method frontend under Umbriel**: `modules/nixos/input-method.nix` keeps `i18n.inputMethod.fcitx5.waylandFrontend = false` for GNOME Mutter (`text-input-v3` only, no `zwp_input_method_v1`/`v2`), using `GTK_IM_MODULE=fcitx` and `QT_IM_MODULE=fcitx`. Re-evaluate `waylandFrontend = true`, `zwp_virtual_keyboard_v1`, and Chromium/Electron `NIXOS_OZONE_WL` / `--enable-wayland-ime` behavior under Umbriel.
- **Non-inherited GNOME specialisation**: Move `profiles/desktop-gnome.nix` into a non-inherited `specialisation` while keeping `hosts/inspiron-7620/common.nix` and `home/minhqng/default.nix` shared.
- **Theme synchronization**: `modules/home/terminal.nix` intentionally omits a fixed Ghostty color theme so future Noctalia theming can manage colors without fighting Home Manager.

## Known Limitations & Technical Debt

- **Mutable application state**: `~/.config/fcitx5/` (Fcitx5 profile and Lotus mode preferences), `~/.config/BraveSoftware/Brave-Origin/`, `~/.config/Code/` (VS Code settings, not yet initialized before documentation freeze), and `~/.local/share/keyrings/` remain intentionally mutable outside Nix Store and Git.
- **GNOME tray indicator**: No GNOME Shell extension (`kimpanel` / `appindicator`) is enabled; Fcitx5 uses its built-in switcher popup.
- **Static analysis baseline**: `statix check .` still reports pre-existing style warnings (`empty_pattern`, `repeated_keys`) across existing modules, and `deadnix .` reports one pre-existing unused `pkgs` argument in `hosts/inspiron-7620/hardware-configuration.nix`.
- **Migration backups & GC**: Pre-migration user backups (including relocated legacy `~/.gitconfig`) are stored outside Git under `~/.local/state/nix-config/`. Automatic Nix GC remains disabled (`nix.gc.automatic = false`) while `configurationLimit = 10` is active; run manual store GC periodically as generations accumulate.
- **Clean-tree revision tracking**: `system.configurationRevision` evaluates to `null` when building from a dirty working tree; always commit before building deployable system revisions.

## Security

Private credentials, recovery material, and mutable application state are excluded from this repository.

The configuration is intended for personal infrastructure and must be reviewed before deployment on other machines.
