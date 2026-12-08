# Installation & Provisioning Runbook

## 1. Bare-Metal Provisioning Sequence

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
   Set the password for `minhqng` (or `root`) when prompted and reboot into GDM / GNOME.
5. **Restore private data not stored in Git** from encrypted off-device Restic backups (see [`backup.md`](backup.md)):
   - `~/.ssh/` and `~/.gnupg/`
   - `~/.local/share/keyrings/` (GNOME Keyring secrets)
   - `~/.config/mozilla/`, `~/.config/BraveSoftware/`, `~/.config/dconf/`, `~/.local/share/fonts/private/`, `~/Documents/`, `~/Pictures/`, and local repositories.

---

## 2. Everyday Maintenance & Customization

- **Installing new software declaratively**:
  - System-wide services, drivers, or hardware integrations: add to `modules/nixos/*.nix` or [`hosts/inspiron-7620/default.nix`](../../hosts/inspiron-7620/default.nix).
  - User CLI/GUI applications: add to [`modules/home/applications.nix`](../../modules/home/applications.nix) or [`modules/home/development.nix`](../../modules/home/development.nix).
  - Unfree software: explicitly allowlist package names in `unfreePackageNames` inside [`hosts/inspiron-7620/default.nix`](../../hosts/inspiron-7620/default.nix).
- **Customizing GNOME**: Change GNOME Settings normally; `~/.config/dconf/user` stays unmanaged by Home Manager so interactive tweaks persist cleanly across rebuilds.
- **Updating packages and kernel**: See [`updates.md`](updates.md).
- **What Git does not back up**: Passwords, private keys, keyrings, browser cookies/profiles, GNOME `dconf` state, private fonts, personal photos/documents, VM disk images, and container storage.

---

## 3. Creating Linux VMs (`virt-manager`) & User Tools

- **Virtualization**: `qemu_kvm`, `libvirtd`, `OVMF`, `swtpm`, and `virtiofsd` are pre-configured with zero pre-provisioned guests. Download ISOs on demand into `~/Downloads/`, launch `virt-manager` (`qemu:///system`), choose **UEFI (`OVMF`)**, and keep VM disks under `/var/lib/libvirt/images`.
- **Private Windows fonts**: Copy `.ttf`/`.ttc`/`.otf` files into `~/.local/share/fonts/private/` and run `fc-cache -f`. Never commit proprietary fonts to Git.
- **`npm -g` tools**: `NPM_CONFIG_PREFIX` points to `~/.local/share/npm` (`~/.local/share/npm/bin` on `PATH`) so global npm packages stay writable outside `/nix/store`.
