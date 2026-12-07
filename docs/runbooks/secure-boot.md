# Secure Boot (Lanzaboote) Activation Runbook (`inspiron-7620`)

> **WARNING**: Do **not** enroll UEFI keys, clear TPM state, or toggle Secure Boot without explicit authorization and confirmed Windows BitLocker recovery keys. Secure Boot protects bootloader integrity only; the current unencrypted Btrfs root (`nvme0n1p6`) does not provide offline physical confidentiality.

## 1. Current Baseline State

- Module [`modules/nixos/secure-boot.nix`](../../modules/nixos/secure-boot.nix) integrates `lanzaboote` `v1.2.0` and installs `sbctl` (`0.18`).
- `boot.lanzaboote.enable` defaults to `false` so standard `systemd-boot` remains active until firmware enrollment is ready.
- Both NUN and GNOME (`specialisation.gnome`) share boot/Secure Boot policy cleanly (verified via `tests/evaluation.nix`).

## 2. Pre-Flight Checklist (Mandatory Before Key Enrollment)

1. Confirm current boot & UEFI status:
   ```bash
   bootctl status
   sudo sbctl status
   sudo efibootmgr
   ```
2. Back up the entire Linux ESP (`/boot`, `/dev/nvme0n1p5`) to external media:
   ```bash
   sudo tar -cpf ~/nixosboot-esp-backup.tar -C /boot .
   ```
3. Boot Windows 11 (`/dev/nvme0n1p3`) once and verify Device Encryption / BitLocker status (`manage-bde -status`). **Export and verify your BitLocker recovery key off-device** before changing firmware Secure Boot mode!

## 3. Generate Keys, Build Signed UKIs, and Enroll

1. Reboot into Dell UEFI Setup (`F2`) and clear Secure Boot keys / put firmware into **Setup Mode** (keep Windows ESP `/dev/nvme0n1p1` untouched).
2. Boot Linux and generate + verify custom keys while keeping Microsoft third-party/UEFI CA trust for Windows 11:
   ```bash
   sudo sbctl create-keys
   sudo sbctl enroll-keys --microsoft
   sudo sbctl status
   ```
3. Set `boot.lanzaboote.enable = lib.mkForce true;` (or toggle `mkDefault true` cleanly on a Secure Boot branch) in `modules/nixos/secure-boot.nix`, evaluate, build, and stage boot entries:
   ```bash
   nix flake check --no-update-lock-file
   sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file
   sudo sbctl verify
   ```
   Confirm `sbctl verify` reports signed `.efi` UKIs for **both** NUN and the `gnome` specialisation inside `/boot/EFI/Linux/`.
4. Reboot, enable **Secure Boot** in Dell UEFI Setup, and verify:
   - `bootctl status` reports `Secure Boot: enabled (user)`.
   - Default NUN entry boots.
   - Specialisation GNOME entry boots.
   - Windows Boot Manager still boots cleanly without BitLocker recovery prompts (keep recovery key ready just in case).

## 4. Recovery on Signing / Boot Failure

- Enter Dell UEFI Setup (`F2`) and temporarily disable Secure Boot.
- Boot the previous signed/unsigned `systemd-boot` generation (`nix-env --list-generations` / restore `/boot` backup if needed), revert `boot.lanzaboote.enable = false`, and run `sudo nixos-rebuild boot`.
