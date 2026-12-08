# System Recovery Runbook

## 1. Recovery Layers Overview

Note the strict distinction:
- A **Git commit / tag** preserves source declarations only. It does **not** retain compiled binaries if deleted from `/nix/store`.
- A **NixOS generation + `/boot/loader/entries/*`** preserves a complete offline-bootable closure.

## 2. Boot-Level Recovery

1. **Previous known-good generation**: Hold Space (or wait 3s) at the `systemd-boot` menu and select a previous known-good NixOS generation.
2. **Rollback from TTY / live ISO**: Activate any retained generation via `/nix/var/nix/profiles/system-*-link/bin/switch-to-configuration switch` or rebuild from Git with `sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file`.

## 3. Graphical Session / TTY Recovery

- Switch to a clean text console with `Ctrl+Alt+F3` (VT1 is `gdm`).
- Inspect display manager & user session logs:
  ```bash
  journalctl -b -u display-manager.service
  journalctl --user -b -u org.gnome.Shell@wayland.service -u xdg-desktop-portal.service
  ```
- Inspect Home Manager activation conflicts:
  ```bash
  systemctl status home-manager-minhqng.service
  ```
  If an unmanaged dotfile collides with a Home Manager symlink target, move the conflicting user file aside (`mv <file> <file>.pre-hm-backup`) and run `sudo systemctl restart home-manager-minhqng.service`.

## 4. Credential, Keyring & Browser Continuity

- Browser cookies and local profiles rely on `~/.local/share/keyrings/` unlocked by GNOME Keyring (`org.freedesktop.secrets`) via the user's Linux login password.
- Always back up `~/.local/share/keyrings/` alongside `~/.config/mozilla/` and `~/.config/BraveSoftware/` (a password change without updating login keyring leaves old secrets encrypted under the previous password; unlock via `seahorse` or update keyring password cleanly).
- Note: Browser sessions/cookies across OS reinstalls are best-effort only; website token revocation, hardware-bound keys, or Chromium/Firefox database schema downgrades cannot be guaranteed across major downgrades.

## 5. EFI / Bootloader Repair

If `systemd-boot` entries vanish after firmware updates:

1. Boot a NixOS live ISO in UEFI mode.
2. Mount Btrfs root and ESP:
   ```bash
   sudo mount -o subvolid=5 /dev/nvme0n1p6 /mnt
   sudo mount -o subvol=nix /dev/nvme0n1p6 /mnt/nix
   sudo mount /dev/nvme0n1p5 /mnt/boot
   ```
3. Reinstall bootloader entries from existing configuration without altering Windows `/dev/nvme0n1p1`:
   ```bash
   sudo nixos-enter --root /mnt -- /run/current-system/bin/switch-to-configuration boot
   ```
