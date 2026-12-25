# Installation

Two paths: converting the existing "No desktop" installation (the normal case), or
reinstalling the machine from scratch. Windows lives on `nvme0n1p1`-`p4` with its own ESP;
neither path touches it.

## A. Existing NixOS "No desktop" installation

1. **Get the repository** (any user shell; `git` is in the base install):

   ```sh
   git clone https://github.com/minhqng/nix-config ~/nix-config
   cd ~/nix-config
   ```

2. **Check the hardware description.** `hosts/inspiron-7620/hardware-configuration.nix` was
   generated on this laptop. After a reinstall or a disk change, regenerate and compare:

   ```sh
   nixos-generate-config --show-hardware-config | nix develop -c nixfmt - \
     | diff - hosts/inspiron-7620/hardware-configuration.nix
   ```

   Only UUIDs and detected modules belong there. Mount options live in `storage.nix`.

3. **Build first, then make it the next boot entry** (the running system is not changed):

   ```sh
   sudo nixos-rebuild boot --flake ~/nix-config#inspiron-7620
   ```

   The first build downloads about 5 GiB, which unpack to 15, and builds the rest itself: Lotus,
   Ghostty, the unfree applications and, until nixos-unstable has Dux 2.2, the Dux suite (14 to 20
   minutes on CI's four cores, before Ghostty was added). The previous generation stays in the boot
   menu.

4. **Reboot.** systemd-boot shows its menu for two seconds, the new entry selected. Windows is not in
   this menu: F12 at power-on or the power menu starts it (docs/desktop.md, "Power and security").
   The nixos-chase-glitch splash hands over to the Dux Greeter.

5. **Sign in.** On a single-user machine the greeter shows the account picker; select the
   account and type the password. The GNOME keyring is unlocked by this password.

## B. Reinstalling from scratch

1. Boot the NixOS installer (graphical or minimal) and connect to the network.
2. Create and mount the filesystems on the Linux partitions only (example layout matching
   this repository: btrfs on `nvme0n1p6` with subvolumes `home` and `nix`, the 2 GiB Linux
   ESP on `nvme0n1p5`). **Do not select or format `nvme0n1p1`-`p4`.**
3. `nixos-generate-config --root /mnt`, then clone this repository to `/mnt/home/<user>/nix-config`
   and copy the new `hardware-configuration.nix` into `hosts/inspiron-7620/`.
4. `nixos-install --flake /mnt/home/<user>/nix-config#inspiron-7620`, set the root password
   when asked, then `nixos-enter --root /mnt -c 'passwd <user>; chown -R <user>:users /home/<user>'`.
5. Reboot and continue with the post-installation steps below.
6. Restore data from backups (docs/backup-and-recovery.md).

## Post-installation (once)

| Step | Command / place |
|---|---|
| Set or confirm the user password (mutable users) | `passwd` |
| Enroll fingerprints | `fprintd-enroll` (repeat with `-f left-index-finger` etc.), or Dux Settings → Lock Screen |
| Remove the installer's leftovers: root channels (silences a Nix warning) and `/etc/nixos` (plain `nixos-rebuild` without `--flake` would otherwise build that bare configuration); the flake replaces both | `sudo rm -rf /root/.nix-channels /root/.nix-defexpr /nix/var/nix/profiles/per-user/root/channels* /etc/nixos/configuration.nix /etc/nixos/hardware-configuration.nix` |
| Import Windows fonts (optional; see docs/fonts.md) | `import-windows-fonts --from-windows` |
| "Reboot to Windows Boot Manager" in the power menu (`Super+X`) | Preset. If Dux says "Boot entry changed", the firmware has renumbered its entries: remove it and add it again under Dux Settings → Power & Sleep → Reboot targets |
| Wi-Fi, VPN, Bluetooth, printers | Dux control centre (`Super+A`) and Settings (`Super+,`) |
| Brave Origin: sign in / Sync, set as default when it asks (already the system default) | Brave |
| Zoom screen sharing on Wayland | Zoom → Settings → Share Screen → Advanced → "PipeWire Mode" |
| GitHub CLI | `gh auth login` |
| Off-device backups (optional) | [backup-and-recovery.md](backup-and-recovery.md), "Tier 2: restic off-device backups" |
| Firmware updates | `fwupdmgr refresh && fwupdmgr get-updates` (apply only when on AC power) |

## Updating the configuration later

Edit, then:

```sh
nix flake check          # or just the fast checks: nix build .#checks.x86_64-linux.{lint,policy}
nh os switch             # or: nh os boot + reboot for kernel/greeter/systemd changes
```

See docs/updates.md for input updates and rollbacks.
