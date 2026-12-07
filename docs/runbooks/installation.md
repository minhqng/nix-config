# Installation & Provisioning Runbook

This runbook distinguishes between a **standard `main`-only clone** (declarative infrastructure only) and the **complete automated workstation provisioning workflow** (infrastructure + automatic restoration of sanitized public desktop preferences from `state/inspiron-7620`).

---

## 1. Normal `main`-Only Clone vs. Complete Automated Provisioning

| Workflow | What Is Retrieved | Requirements | When to Use |
|---|---|---|---|
| **Normal `main`-only clone** | Authoritative declarative NixOS + Home Manager infrastructure and the Mineral Jade baseline (`main`) | Public HTTPS (`https://github.com/minhqng/nix-config.git`) or SSH | Reviewing, building, or deploying a clean declarative baseline without personal GUI overrides |
| **Complete automated provisioning** | Declarative infrastructure (`main`) **plus** validated GUI preferences, user palettes, and approved wallpapers (`state/inspiron-7620`) | Public HTTPS read for initial state restore; SSH key (`~/.ssh`) + encrypted Restic repo later for private data and automatic state push | Rebuilding `inspiron-7620` on bare metal or provisioning a clean environment with personalized NUN state |

The Mineral Jade declarative baseline remains 100% functional offline and without any checkout or access to `state/inspiron-7620`.

---

## 2. Coherent Bare-Metal Provisioning Sequence

1. **Boot NixOS unstable live media** in **UEFI mode**.
2. **Prepare partitions and Btrfs layout** (preserving existing Windows partitions `/dev/nvme0n1p1`–`p4`):
   - Format or reuse the Linux FAT32 EFI System Partition (`/dev/nvme0n1p5`, `4.0 GiB`, mounted at `/boot`).
   - Create/mount the Linux Btrfs partition (`/dev/nvme0n1p6`, top-level `subvolid=5` at `/mnt`) containing subvolumes for root, `home` (`/mnt/home`), `nix` (`/mnt/nix`), `srv`, `tmp`, and `var/tmp` with `compress=zstd:3,noatime,discard=async`.
   - Confirm UUIDs match [`hosts/inspiron-7620/hardware-configuration.nix`](../../hosts/inspiron-7620/hardware-configuration.nix) (`nixos-generate-config --root /mnt --show-hardware-config`).
3. **Clone the declarative `main` branch** (anonymous HTTPS works immediately without SSH keys):
   ```bash
   git clone --branch main https://github.com/minhqng/nix-config.git /mnt/home/minhqng/Projects/nix-config
   ```
4. **Install the locked system configuration** without modifying `flake.lock`:
   ```bash
   sudo nixos-install --flake /mnt/home/minhqng/Projects/nix-config#inspiron-7620 --no-update-lock-file
   ```
   Set the password for `minhqng` (or `root`) when prompted and reboot.
5. **Log into NUN (`noctalia-greeter`) — automatic public state restoration**:
   - Even **before** `~/.ssh` is restored, `noctalia-state-restore.service` runs `Before=noctalia.service`, fetches `state/inspiron-7620` over **anonymous HTTPS**, validates compatibility against the installed Noctalia/Luciole versions, and restores sanitized GUI preferences, custom palettes, and synced wallpapers automatically.
   - Local existing `~/.local/state/noctalia/settings.toml` always stays authoritative; network failures never block login, and missing-state recovery never commits or pushes an empty snapshot over existing remote preferences.
   - *(Optional pre-login CLI drill)*: Run `nix-config-state restore --fetch` manually from a TTY or isolated test environment (works without `~/Projects/nix-config` or SSH credentials).
6. **Restore private data not stored in Git** from encrypted off-device Restic backups (see [`backup.md`](backup.md)):
   - `~/.ssh/` and `~/.gnupg/` (enables automatic fast-forward SSH publication to `state/inspiron-7620` and Git pushes to `main`).
   - `~/.local/share/keyrings/` (GNOME Keyring secrets).
   - `~/.config/mozilla/`, `~/.config/BraveSoftware/`, `~/.local/state/noctalia/` private stores, `~/.local/share/fonts/private/`, `~/Documents/`, `~/Pictures/`, and local repositories.

---

## 3. Everyday Maintenance & Customization

- **Installing new software declaratively**:
  - System-wide services, drivers, or hardware integrations: add to `modules/nixos/*.nix` or [`hosts/inspiron-7620/common.nix`](../../hosts/inspiron-7620/common.nix).
  - Desktop-specific components: place in [`profiles/desktop-nun.nix`](../../profiles/desktop-nun.nix) or [`profiles/desktop-gnome.nix`](../../profiles/desktop-gnome.nix) to preserve desktop isolation.
  - User CLI/GUI applications: add to [`modules/home/applications.nix`](../../modules/home/applications.nix) or [`modules/home/development.nix`](../../modules/home/development.nix).
  - Unfree software: explicitly allowlist package names in `unfreePackageNames` inside `common.nix`.
- **Customizing Noctalia & Luciole**: Change appearance settings normally via Noctalia Settings (`Mod+Comma`). Overrides stay in `~/.local/state/noctalia/settings.toml`, persist automatically via `state/inspiron-7620`, and disappear cleanly when reset to default.
- **Inspecting state synchronization**: Use `nix-config-state status` or `journalctl --user -b -u 'noctalia-state*'`.
- **Updating packages and kernel**: See [`updates.md`](updates.md).
- **What Git does not back up**: Passwords, private keys, keyrings, encrypted clipboard/notification history, browser cookies/profiles, private fonts, personal photos/documents, VM disk images, and container storage.

---

## 4. Creating Linux VMs (`virt-manager`) & User Tools

- **Virtualization**: `qemu_kvm`, `libvirtd`, `OVMF`, `swtpm`, and `virtiofsd` are pre-configured with zero pre-provisioned guests. Download ISOs on demand into `~/Downloads/`, launch `virt-manager` (`qemu:///system`), choose **UEFI (`OVMF`)**, and keep VM disks under `/var/lib/libvirt/images`.
- **Private Windows fonts**: Copy `.ttf`/`.ttc`/`.otf` files into `~/.local/share/fonts/private/` and run `fc-cache -f`. Never commit proprietary fonts to Git.
- **`npm -g` tools**: `NPM_CONFIG_PREFIX` points to `~/.local/share/npm` (`~/.local/share/npm/bin` on `PATH`) so global npm packages stay writable outside `/nix/store`.
