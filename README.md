# minhqng/nix-config

**Personal Nix Infrastructure**

*Isolated Desktops. Unified State. Reproducible Infrastructure.*

Reproducible NixOS unstable and Home Manager workstation configuration for `inspiron-7620` (`x86_64-linux`), combining an isolated dual-desktop architecture, the Mineral Jade visual system, a rolling upstream stable kernel policy, and automated desktop preference synchronization.

## Architecture & Desktops

- **Single installation, shared identity**: One NixOS installation with one persistent user (`minhqng`, UID `1000`, GID `100`) and home directory (`/home/minhqng`), shared GNOME Keyring (`org.freedesktop.secrets`), Firefox & Brave Origin profiles, Fcitx5 user state, and development toolchains.
- **Primary desktop (`inspiron-7620` parent — Full NUN)**: `umbriel` Wayland scrolling compositor + `noctalia` shell + `luciole` file manager/portal + `noctalia-greeter` (`greetd`), styled with the Mineral Jade design system and `waylandFrontend` Fcitx5 Lotus input.
- **Alternative desktop (`specialisation.gnome`, `inheritParentConfig = false`)**: Curated Full GNOME (`gdm` + `gnome-shell` + `mutter` + `nautilus`) with isolated `fcitx5-lotus-server` (`uinput_proxy`) and zero NUN service or config leakage.
- **Emergency single-desktop outputs**: `inspiron-7620-nun` and `inspiron-7620-gnome` compose the exact same shared host modules and desktop profiles for isolated builds and recovery.
- **Native modules only**: Standard NixOS and Home Manager modules without flake wrapper frameworks or third-party home managers.

## Technology Stack

- **OS & Home**: NixOS (`nixos-unstable`) + integrated Home Manager (`stateVersion = "26.11"`), `systemd-boot` (`configurationLimit = 10`), `lanzaboote` Secure Boot module (staged/disabled until firmware enrollment).
- **Kernel & Hardware**: Rolling latest stable upstream Linux via `pkgs.linuxPackages_latest`, Intel Iris Xe (`i915`, VA-API, Vulkan), PipeWire/WirePlumber/RTKit, `power-profiles-daemon`, `zramSwap` (`zstd`), Btrfs (`compress=zstd:3,noatime,discard=async`), active-seat WebHID `uaccess`, CUPS + Avahi/SANE.
- **Applications & Toolchains**: Ghostty + Starship (`catppuccin-powerline`), VS Code (`nixd`, `clangd`, Pylance/Ruff, ShellCheck, LLDB), GCC/Clang/CMake/Ninja/Valgrind, Python 3.15 + `uv` + `ruff`, Node.js 24, Android Studio + ADB, Firefox, Brave Origin, ONLYOFFICE, PdfCraft, Mission Center, Zoom, Podman Desktop.
- **Containers, Virtualization & Backup**: Docker Engine (`enableOnBoot = false`), rootless Podman, KVM/QEMU/libvirt (`virt-manager`), daily `btrbk` read-only `/home` snapshots (`/.snapshots`), and `restic` CLI for encrypted off-device backups.

## Repository Organization & Branch Model

The repository maintains **two permanent branches** with strict separation of concerns:

- **`main` (Declarative Infrastructure)**: Authoritative NixOS modules, Home Manager configuration, Mineral Jade tokens/wallpapers, Umbriel/Noctalia/Luciole baselines, `nix-config-state` tooling, tests, runbooks, `flake.nix`, and `flake.lock`.
- **`state/inspiron-7620` (Sanitized GUI Snapshots)**: Dedicated orphan branch managed automatically in an isolated Git worktree (`~/.local/state/nix-config-state/worktrees/inspiron-7620`). Stores privacy-sanitized Noctalia/Luciole GUI overrides, custom user palettes, and approved portable wallpapers—never merged into `main`.

```text
nix-config/
├── flake.nix                    # Inputs, 3 NixOS targets, checks, formatter, devShell
├── flake.lock                   # Authoritative dependency lockfile
├── AGENTS.md                    # Long-term engineering & safety contract
├── assets/
│   ├── theme/mineral-jade.nix   # Authoritative Mineral Jade, Glacier, AurumSlate tokens
│   └── wallpapers/              # Aspect-matched lossless WebP wallpapers (eDP-1 & HDMI-A-1)
├── hosts/inspiron-7620/         # Shared host identity (common.nix), NUN+GNOME composition, HW config
├── profiles/                    # Isolated desktop-nun.nix and desktop-gnome.nix profiles
├── modules/
│   ├── nixos/                   # Boot/kernel policy, Lanzaboote, storage, containers, virt, backup
│   └── home/                    # Shell, Ghostty, Git, VS Code, apps, toolchains, desktop/nun/*
├── home/minhqng/                # User Home Manager entrypoint and weather/location preferences
├── tools/desktop-state-sync/    # `nix-config-state` Python sanitizer, Git worktree & restore CLI
├── tests/
│   ├── evaluation.nix           # Pure-Nix architecture, design, and isolation assertions
│   ├── desktop-state-sync/      # Isolated end-to-end state-sync & security test suite
│   └── acceptance.md            # Bare-metal runtime acceptance checklist
├── docs/                        # Architecture, Mineral Jade spec, keymap, manifest, inventory, runbooks
└── .github/workflows/           # CI validation, system builds, and candidate flake update PRs
```

## Configuration Ownership & Preference Sync

1. **Declarative ownership**: NixOS and Home Manager (`modules/home/desktop/nun/*`) own system security (`lockscreen`, `idle`, `polkit`, `hooks`), keybindings, display geometry, and the Mineral Jade baseline (`~/.config/noctalia/config.toml`). The baseline works standalone even without access to `state/inspiron-7620`.
2. **Everyday GUI customization**: Customize Noctalia or Luciole normally through their graphical Settings UI; changes apply immediately to mutable Layer B files (`~/.local/state/noctalia/settings.toml`, `~/.config/luciole/settings.toml`) and override Layer A defaults. Resetting a setting to default clears its override automatically.
3. **Automatic background sync**: `systemd` path/timer user units (`noctalia-state-*`, NUN only) coalesce writes over a 25-second quiet window, filter keys through a default-deny allowlist + `gitleaks`/private-path checks, validate against `noctalia config validate` / `luciole config validate`, commit to `state/inspiron-7620`, and fast-forward push over SSH.
4. **Automatic fresh restoration**: Public state snapshots are fetched over **anonymous HTTPS** (`https://github.com/minhqng/nix-config.git`) before Noctalia starts, without requiring SSH keys first, while existing local preferences always remain authoritative.
5. **Inspecting sync status**: Run `nix-config-state status` or `systemctl --user status noctalia-state-watch.path noctalia-state-restore.service` (see [`docs/runbooks/desktop-state-sync.md`](docs/runbooks/desktop-state-sync.md)).

## Installation, Updates & Recovery Entrypoints

- **Fresh provisioning**: [`docs/runbooks/installation.md`](docs/runbooks/installation.md) distinguishes a normal `main`-only infrastructure clone from the complete provisioning workflow that restores both system infrastructure and public GUI preferences.
- **Installing software declaratively**: System services/hardware belong in [`hosts/inspiron-7620/common.nix`](hosts/inspiron-7620/common.nix) or `modules/nixos/*.nix` (with desktop-only packages in `profiles/desktop-{nun,gnome}.nix`); user CLI/GUI apps belong in `modules/home/*.nix`; unfree packages must be added explicitly to `unfreePackageNames` in `common.nix`.
- **Updating packages & kernel**: [`docs/runbooks/updates.md`](docs/runbooks/updates.md) documents targeted flake updates (`llm-agents`/`nix-index-database` vs coordinated `nixpkgs`/`noctalia`/`umbriel`/`luciole`), `nvd diff`, and `nixos-rebuild boot`.
- **Rollback & failed deployment recovery**: [`docs/runbooks/recovery.md`](docs/runbooks/recovery.md) covers `systemd-boot` generation selection (`Gen 10` and recent known-good generations), `specialisation.gnome` fallback, Home Manager conflict resolution, and `nix-config-state restore`.
- **What Git does not back up**: Private credentials (`~/.ssh`, `~/.gnupg`, `~/.local/share/keyrings`), encrypted Noctalia notification/clipboard stores, browser profiles/cookies, personal media (`~/Pictures`), private fonts, local documents/projects, and VM/container data are excluded from Git and require encrypted off-device Restic backups paired with local `btrbk` snapshots ([`docs/runbooks/backup.md`](docs/runbooks/backup.md)).

## Validation Commands

Do **not** activate system configurations or enroll firmware keys without explicit authorization.

```bash
nix fmt -- --fail-on-change
nix flake check --no-build --no-update-lock-file
nix flake check --no-update-lock-file
nix develop --no-update-lock-file --command python3 -m unittest -v tests/desktop-state-sync/test_state_sync.py
nix build .#nixosConfigurations.inspiron-7620-nun.config.system.build.toplevel --no-update-lock-file --out-link result-nun
nix build .#nixosConfigurations.inspiron-7620-gnome.config.system.build.toplevel --no-update-lock-file --out-link result-gnome
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result-production
```

## Documentation Index

- Architecture & isolation matrix: [`docs/architecture.md`](docs/architecture.md)
- Mineral Jade design system: [`docs/desktop-design.md`](docs/desktop-design.md)
- Keymap & gesture reference: [`docs/keybindings.md`](docs/keybindings.md)
- Software manifest: [`docs/software-manifest.md`](docs/software-manifest.md)
- Machine & state inventory: [`docs/state-inventory.md`](docs/state-inventory.md)
- Scoped workarounds: [`docs/workarounds.md`](docs/workarounds.md)
- Operational runbooks: [`docs/runbooks/`](docs/runbooks)
- Runtime acceptance checklist: [`tests/acceptance.md`](tests/acceptance.md)

## Licensing

Repository-authored Nix expressions, tooling, documentation, and workflow files are licensed under the [MIT License](LICENSE). Third-party software, fonts, and upstream packages retain their respective licenses.
