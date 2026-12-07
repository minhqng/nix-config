# Installation & Provisioning Runbook

## 1. Bare-Metal Reconstruction (After Full SSD Replacement)

1. Boot the NixOS unstable graphical or minimal live ISO in **UEFI mode**.
2. Partition the NVMe drive (GPT):
   - Preserve or create a FAT32 EFI System Partition (`>= 1 GiB`, recommended `4 GiB`, mount `/boot`).
   - Create a Btrfs Linux partition (`nixos`), top-level subvolume (`subvolid=5` at `/mnt`) containing subvolumes `@`/root, `home` (`/mnt/home`), `nix` (`/mnt/nix`), `srv`, `tmp`, and `var/tmp` mounted with `compress=zstd:3,noatime,discard=async`.
   - Generate hardware configuration cleanly: `nixos-generate-config --root /mnt`, then verify UUIDs match `hosts/inspiron-7620/hardware-configuration.nix`.
3. Clone this repository onto `/mnt/home/minhqng/Projects/nix-config` (or use `git clone --branch main https://github.com/minhqng/nix-config`).
4. Install without updating `flake.lock`:
   ```bash
   sudo nixos-install --flake /mnt/home/minhqng/Projects/nix-config#inspiron-7620 --no-update-lock-file
   ```
5. Reboot, sign in as `minhqng`, and restore personal data (`~/.ssh`, `~/.gnupg`, browser profiles, `~/.local/share/fonts/private/`, projects) from the encrypted Restic repository (see [`backup.md`](backup.md)).
6. **Automatic Desktop Preference Restore**: Once `~/.ssh` credentials (and `gcr-ssh-agent` SSH key) are present, either run `nix-config-state restore --fetch` before opening the desktop or simply log into **NUN** — `noctalia-state-restore.service` automatically pulls `state/inspiron-7620` and restores sanitized Noctalia/Luciole overrides, user palettes, and synced wallpapers before `noctalia.service` starts (see [`desktop-state-sync.md`](desktop-state-sync.md)).

## 2. Creating Linux VMs for LFCS Study (`virt-manager`)

Virtualization infrastructure (`qemu_kvm`, `libvirtd`, `OVMF`, `swtpm`, `virtiofsd`) is pre-installed with **zero** persistent guest VMs or ISOs provisioned.

1. Download a Linux ISO on demand (for example Ubuntu Server or Rocky Linux) into `~/Downloads/`.
2. Launch **Virtual Machine Manager** (`virt-manager`) or check daemon readiness (`virsh uri` -> `qemu:///system`).
3. Create VM -> Local install media -> select **UEFI (`OVMF`)** firmware -> standard `default` NAT network.
4. Keep guest virtual disks inside libvirt's pool (`/var/lib/libvirt/images`) or a dedicated VM folder rather than sharing `/home/minhqng` broadly with guests.

## 3. Private Windows Fonts & User-Global `npm` Packages

- **Private fonts**: Copy licensed Windows font files (`.ttf`/`.ttc`/`.otf`) into `~/.local/share/fonts/private/` and run `fc-cache -f`. Never commit proprietary fonts to Git.
- **`npm -g` tools**: `NPM_CONFIG_PREFIX` points to `~/.local/share/npm` (and `~/.local/share/npm/bin` is on `PATH`), keeping global packages outside `/nix/store`.
