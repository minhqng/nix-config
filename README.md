# minhqng/nix-config

**Personal Nix Infrastructure**

*Minimal. Coherent. Fully Declarative.*

Reproducible NixOS unstable and Home Manager workstation configuration for `inspiron-7620` (`x86_64-linux`), consolidated on curated Full GNOME (`gdm` + `gnome-shell` + `mutter` + `nautilus`), the Mineral Jade Atelier terminal experience (`Ghostty` + `Fastfetch`), and a rolling upstream stable Linux kernel policy.

## Architecture & Desktop

- **Single consolidated desktop**: Curated Full GNOME (`modules/nixos/gnome.nix`: `gdm` + `gnome-shell` + `mutter` + `nautilus`) with redundant default applications excluded and unused background sharing/remote daemons disabled.
- **Unified identity & persistent user state**: One persistent user (`minhqng`, UID `1000`, GID `100`, `/home/minhqng`) with shared `en_US.UTF-8` locale, `Asia/Ho_Chi_Minh` timezone, GNOME Keyring (`org.freedesktop.secrets`), Firefox & Brave Origin profiles, Fcitx5 Lotus input (`fcitx5-lotus-server@minhqng.service` via `uinput_proxy`), and development toolchains. GNOME user `dconf` settings stay intentionally unmanaged by Home Manager so interactive desktop preferences persist across upgrades.
- **Native modules only**: Standard NixOS and Home Manager modules without wrapper frameworks or third-party flake abstraction layers.

## Technology Stack

- **OS & Home**: NixOS (`nixos-unstable`) + integrated Home Manager (`stateVersion = "26.11"`), `systemd-boot` (`configurationLimit = 10`), `lanzaboote` Secure Boot module (staged/disabled until firmware enrollment).
- **Kernel & Hardware**: Rolling latest stable upstream Linux via `pkgs.linuxPackages_latest`, Intel Iris Xe (`i915`, VA-API, Vulkan), PipeWire/WirePlumber/RTKit, `power-profiles-daemon`, `zramSwap` (`zstd`), Btrfs (`compress=zstd:3,noatime,discard=async`), active-seat WebHID `uaccess`, CUPS + Avahi/SANE.
- **Applications & Toolchains**: Ghostty (Mineral Jade themes, `0.96` opacity) + Fastfetch (`ff` / `fffull`) + Starship (`catppuccin-powerline`), VS Code (`nixd`, `clangd`, Pylance/Ruff, ShellCheck, LLDB), GCC/Clang/CMake/Ninja/Valgrind, Python 3.15 + `uv` + `ruff`, Node.js 24, Android Studio + ADB, Firefox, Brave Origin, ONLYOFFICE, PdfCraft, Mission Center, Zoom, Podman Desktop.
- **Containers, Virtualization & Backup**: Docker Engine (`enableOnBoot = false`), rootless Podman, KVM/QEMU/libvirt (`virt-manager`), daily `btrbk` read-only `/home` snapshots (`/.snapshots`), and `restic` CLI for encrypted off-device backups.

## Repository Organization

```text
nix-config/
├── flake.nix                    # Inputs, inspiron-7620 target, checks, formatter, devShell
├── flake.lock                   # Authoritative dependency lockfile
├── AGENTS.md                    # Long-term engineering & safety contract
├── assets/
│   ├── terminal/                # Mineral Flake ASCII emblems for Fastfetch
│   └── theme/mineral-jade.nix   # Authoritative Mineral Jade, Glacier, AurumSlate terminal tokens
├── hosts/inspiron-7620/         # Host composition (default.nix) & hardware identity (hardware-configuration.nix)
├── modules/
│   ├── nixos/                   # GNOME, Fcitx5/uinput, boot/kernel, Lanzaboote, storage, containers, virt, backup
│   └── home/                    # Shell, Ghostty, Fastfetch, Git, VS Code, apps, toolchains
├── home/minhqng/                # User Home Manager entrypoint and terminal preferences
├── tests/
│   ├── evaluation.nix           # Pure-Nix architecture, GNOME consolidation, and Lanzaboote assertions
│   └── acceptance.md            # Bare-metal runtime acceptance checklist
├── docs/                        # Architecture, terminal design, manifest, inventory, workarounds, runbooks
└── .github/workflows/           # CI validation, system builds, and candidate flake update PRs
```

## Installation, Updates & Recovery Entrypoints

- **Fresh provisioning**: [`docs/runbooks/installation.md`](docs/runbooks/installation.md) covers bare-metal UEFI/Btrfs provisioning preserving Windows dual-boot partitions, declarative software placement, and restoring private off-device backups.
- **Installing software declaratively**: System services/hardware belong in [`hosts/inspiron-7620/default.nix`](hosts/inspiron-7620/default.nix) or `modules/nixos/*.nix`; user CLI/GUI apps belong in `modules/home/*.nix`; unfree packages must be added explicitly to `unfreePackageNames` in `hosts/inspiron-7620/default.nix`.
- **Updating packages & kernel**: [`docs/runbooks/updates.md`](docs/runbooks/updates.md) documents targeted flake updates (`llm-agents`/`nix-index-database` vs core inputs), `nvd diff`, and `nixos-rebuild boot`.
- **Rollback & failed deployment recovery**: [`docs/runbooks/recovery.md`](docs/runbooks/recovery.md) covers `systemd-boot` generation selection, GDM/Home Manager TTY conflict recovery, and EFI bootloader repair.
- **What Git does not back up**: Private credentials (`~/.ssh`, `~/.gnupg`, `~/.local/share/keyrings`), browser profiles/cookies, GNOME `dconf` state, personal media (`~/Pictures`), private fonts, local documents/projects, and VM/container data require encrypted off-device Restic backups paired with local `btrbk` snapshots ([`docs/runbooks/backup.md`](docs/runbooks/backup.md)).

## Validation Commands

Do **not** activate system configurations or enroll firmware keys without explicit authorization.

```bash
nix fmt -- --fail-on-change
nix flake check --no-build --no-update-lock-file
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result
```

## Documentation Index

- Architecture overview: [`docs/architecture.md`](docs/architecture.md)
- Mineral Jade Atelier terminal design: [`docs/terminal-design.md`](docs/terminal-design.md)
- Software manifest: [`docs/software-manifest.md`](docs/software-manifest.md)
- Machine & state inventory: [`docs/state-inventory.md`](docs/state-inventory.md)
- Scoped workarounds: [`docs/workarounds.md`](docs/workarounds.md)
- Operational runbooks: [`docs/runbooks/`](docs/runbooks)
- Runtime acceptance checklist: [`tests/acceptance.md`](tests/acceptance.md)

## Licensing

Repository-authored Nix expressions, documentation, and workflow files are licensed under the [MIT License](LICENSE). Third-party software, fonts, and upstream packages retain their respective licenses.
