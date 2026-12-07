# minhqng/nix-config

**Personal Nix Infrastructure**
*Isolated Desktops. Unified State. Reproducible Infrastructure.*

Personal NixOS and Home Manager configurations for reproducible workstations, isolated desktop environments, and resilient system operations.

## Overview

This repository configures the `inspiron-7620` (`x86_64-linux`) engineering workstation on NixOS unstable with integrated Home Manager:

- **One NixOS installation** with two isolated desktop profiles under one persistent user (`minhqng`, UID `1000`, GID `100`) and home directory (`/home/minhqng`):
  - **Primary desktop (parent)**: Full **NUN** (`umbriel` compositor + `noctalia` shell + `luciole` file manager/portal + `noctalia-greeter`/`greetd`).
  - **Alternative desktop (`specialisation.gnome`, `inheritParentConfig = false`)**: Curated Full **GNOME** (`gdm` + `gnome-shell` + `mutter` + `nautilus`).
- **Independent emergency & validation outputs**: `inspiron-7620-nun` and `inspiron-7620-gnome` compose the exact same shared host modules and desktop profiles for isolated builds and recovery.
- **Native modules only**: Standard NixOS and Home Manager modules without flake frameworks, custom deployment wrappers, or external home managers.

## Repository Layout

```text
nix-config/
├── flake.nix                  # Inputs, outputs (3 NixOS targets, checks, formatter, devShell)
├── flake.lock                 # Authoritative dependency lockfile
├── AGENTS.md                  # Engineering, safety, and verification guidelines
├── LICENSE                    # MIT License (repository configuration only)
├── treefmt.nix                # Repository formatting configuration (nixfmt)
├── hosts/inspiron-7620/
│   ├── common.nix             # Shared identity, locale, packages, unfree policy, invariants
│   ├── default.nix            # Production composition (NUN parent + non-inherited GNOME specialisation)
│   └── hardware-configuration.nix
├── assets/
│   ├── theme/                 # Authoritative Mineral Jade, Glacier, AurumSlate tokens
│   └── wallpapers/            # Aspect-matched lossless WebP wallpapers (eDP-1 & HDMI-A-1)
├── profiles/
│   ├── desktop-nun.nix        # NUN stack, Mineral Jade noctalia-greeter, Wayland Fcitx5, NUN utilities
│   └── desktop-gnome.nix      # Curated GNOME stack, GDM, service exclusions, uinput Lotus helper
├── modules/
│   ├── nixos/                 # System subsystems (boot/kernel policy, lanzaboote, storage, containers, virt, backup)
│   └── home/                  # User configs (bash, starship, ghostty, git/delta/gh, apps, dev toolchains, vscode, desktop/nun/*)
├── home/minhqng/default.nix   # Shared user Home Manager entry point
├── tests/
│   ├── evaluation.nix         # Pure-Nix architectural, design-invariant, and isolation assertions
│   └── acceptance.md          # Bare-metal runtime acceptance checklist
├── docs/
│   ├── architecture.md        # System design, isolation boundaries, and trade-offs
│   ├── desktop-design.md      # Mineral Jade design system, contrast matrix, bar & wallpaper spec
│   ├── keybindings.md         # Collision-audited Umbriel keymap and touchpad gesture reference
│   ├── software-manifest.md   # Complete evaluated package and integration inventory
│   ├── state-inventory.md     # Machine hardware, partitions, closures, and persistent state baseline
│   ├── workarounds.md         # Scoped compatibility decisions and removal conditions
│   └── runbooks/              # Installation, deployment, updates, backup, recovery, Secure Boot
└── .github/workflows/         # CI validation, system builds, and candidate flake update PRs
```

## Quick Validation Commands

Do **not** activate system configurations or enroll firmware keys without explicit authorization and review.

```bash
nix fmt -- --fail-on-change
nix flake check --no-build --no-update-lock-file
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620-nun.config.system.build.toplevel --no-update-lock-file --out-link result-nun
nix build .#nixosConfigurations.inspiron-7620-gnome.config.system.build.toplevel --no-update-lock-file --out-link result-gnome
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result-production
```

## Operational Documentation

- Architecture: [`docs/architecture.md`](docs/architecture.md)
- Desktop design system: [`docs/desktop-design.md`](docs/desktop-design.md)
- Keymap & gestures: [`docs/keybindings.md`](docs/keybindings.md)
- Software manifest: [`docs/software-manifest.md`](docs/software-manifest.md)
- Machine and state inventory: [`docs/state-inventory.md`](docs/state-inventory.md)
- Workarounds: [`docs/workarounds.md`](docs/workarounds.md)
- Runbooks: [`docs/runbooks/`](docs/runbooks)
- Runtime acceptance checklist: [`tests/acceptance.md`](tests/acceptance.md)

## Licensing Note

Repository-authored Nix expressions, documentation, and workflow files are licensed under the [MIT License](LICENSE). Third-party software, fonts, and upstream packages retain their own respective licenses.
