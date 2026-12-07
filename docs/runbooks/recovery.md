# System Recovery Runbook

## 1. Recovery Layers Overview

Note the strict distinction:
- A **Git commit / tag** preserves source declarations only. It does **not** retain compiled binaries if deleted from `/nix/store`.
- A **NixOS generation + `/boot/loader/entries/*`** preserves a complete offline-bootable closure.

## 2. Boot-Level Recovery

1. **Previous known-good generation**: Hold Space (or wait 3s) at the `systemd-boot` menu and select a previous known-good NixOS generation (for example `Gen 10`, the Revision 3.0 `6.18.66` baseline, or the immediately preceding accepted generation).
2. **GNOME fallback within current generation**: In `systemd-boot`, pick the `nixos-generation-*-GNOME-*` entry (built by `specialisation.gnome`) if NUN fails after login/greeter update.
3. **Emergency single-desktop build**: If one desktop module breaks upstream, build or boot the independent flake output:
   ```bash
   sudo nixos-rebuild boot --flake .#inspiron-7620-gnome --no-update-lock-file
   # or
   sudo nixos-rebuild boot --flake .#inspiron-7620-nun --no-update-lock-file
   ```

## 3. Graphical Session / TTY Recovery

- Switch to a clean text console with `Ctrl+Alt+F3` (VT1 is `greetd`/`gdm`).
- Inspect display manager & user session logs:
  ```bash
  journalctl -b -u display-manager.service
  journalctl --user -b -u noctalia.service -u xdg-desktop-portal.service
  ```
- Inspect Home Manager activation conflicts:
  ```bash
  systemctl status home-manager-minhqng.service
  ```
  If an unmanaged dotfile collides with a Home Manager symlink target, move the conflicting user file aside (`mv <file> <file>.pre-hm-backup`) and run `sudo systemctl restart home-manager-minhqng.service`.

- Inspect or recover synchronized GUI desktop preferences (`state/inspiron-7620`):
  ```bash
  nix-config-state status
  nix-config-state pause                    # Prevent automatic overwrites while debugging
  nix-config-state restore --fetch --force  # Fetches anonymously via HTTPS, backs up ~/.local/state/noctalia to backups/ first, and applies
  systemctl --user status noctalia-state-restore.service noctalia-state-watch.path
  ```
  Note: If booting an older NixOS generation (e.g., Generation 10) whose Noctalia binary rejects a newer remote `config_version`, `nix-config-state` fails closed cleanly and keeps Layer A defaults intact rather than corrupting `~/.local/state/noctalia/settings.toml`. See [`desktop-state-sync.md`](desktop-state-sync.md).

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
