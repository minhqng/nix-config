# Backup and recovery

| Layer | Protects against | Where |
|---|---|---|
| NixOS generations | A bad configuration or update | `/nix`, boot menu (the newest 5) |
| Git | Losing the configuration | this repository (GitHub) |
| **Tier 1:** btrbk snapshots of `/home` | Deleted or overwritten files | same disk, `/.snapshots` |
| **Tier 2:** restic | Disk failure, theft, ransomware | off-device repository (USB disk, NAS, S3/B2/SFTP) |

Tier 1 is enabled and needs no setup. Tier 2 needs a repository and a password that
exist only outside Git; then one option turns it on.

## Tier 1: hourly snapshots of /home

btrbk (`hosts/inspiron-7620/storage.nix`) takes a read-only btrfs snapshot of the `home`
subvolume every hour, keeping all from the last 6 hours, then hourly for 48 h, daily for
14 days and weekly for 4 weeks. Snapshots are instant and use space only for changed data.

Your own files come back without root: *Previous Versions* in the launcher, or

```sh
ls /.snapshots                                        # home.20261210T1400 …
cp -a /.snapshots/home.20261210T1400/minhqng/Documents/report.docx ~/Documents/
sudo btrbk -c /etc/btrbk/home.conf list snapshots     # what exists
sudo btrbk -c /etc/btrbk/home.conf run                # take one now
```

Snapshots live on the same disk: they do not survive a disk failure.

## Tier 2: restic off-device backups

Daily (catch-up after sleep), encrypted and deduplicated, with a 10 % data-verification
check after each run and retention of 7 daily, 4 weekly and 6 monthly snapshots. It covers
`/home` (minus caches, Trash, Downloads, container images, build outputs) plus Wi-Fi and
VPN profiles, Bluetooth pairings, printer queues and fingerprint metadata.

### Enable

1. Choose a repository: a USB disk (`/run/media/minhqng/backup/restic`), an SFTP host
   (`sftp:user@nas:/backups/inspiron`), or S3/B2 (`s3:…`, `b2:…`).
2. Store the secrets as root-only files, **outside this repository**:

   ```sh
   sudo install -d -m 0700 /etc/restic
   echo 'sftp:user@nas:/backups/inspiron' | sudo tee /etc/restic/repository >/dev/null
   sudo sh -c 'umask 077; head -c 32 /dev/urandom | base64 > /etc/restic/password'
   # cloud backends only: sudo install -m 0600 /dev/stdin /etc/restic/env <<< 'B2_ACCOUNT_ID=…'
   ```

   Also store the password in your password manager. Without it the backups cannot be
   read.
3. Initialize once: `sudo restic -r "$(sudo cat /etc/restic/repository)" -p /etc/restic/password init`
4. Turn it on in `hosts/inspiron-7620/default.nix` and rebuild:

   ```nix
   workstation.backup.offsite = {
     enable = true;
     # environmentFile = "/etc/restic/env";              # cloud credentials
     # requiredMountPoint = "/run/media/minhqng/backup";  # USB disk: skip when absent
   };
   ```

5. First run and check: `sudo systemctl start restic-backups-offsite && sudo restic-offsite snapshots`.

`restic-offsite` is a wrapper with the repository, password and credentials already set, so
any restic command works: `sudo restic-offsite check`, `… stats`, `… ls latest`.

### Restore

```sh
sudo restic-offsite snapshots
sudo restic-offsite restore latest --target /tmp/restore --include /home/minhqng/Documents
sudo restic-offsite mount /mnt/restic        # browse every snapshot as folders (Ctrl+C to stop)
```

Copy restored files back into place and fix ownership (`sudo chown -R minhqng:users …`).

## Disaster recovery (new or wiped disk)

1. Reinstall following [install.md](install.md) section B. The configuration comes from
   GitHub; nothing else is needed to rebuild the system itself.
2. Restore user data: with the repository URL and password from your password manager,
   `restic -r <repo> restore latest --target / --include /home/minhqng`
   (or restore to a temporary directory and move into place).
3. Restore system state as needed from the same snapshot:
   `/etc/NetworkManager/system-connections` (then `sudo systemctl restart NetworkManager`),
   `/var/lib/bluetooth`, `/var/lib/cups`.
4. Set your password (`passwd`), enroll fingerprints again (`fprintd-enroll`; templates are
   bound to the sensor) and re-run `import-windows-fonts --from-windows` if Windows is still
   present (the imported fonts are also in the restored `/home`).

## System recovery

| Problem | Recovery |
|---|---|
| New generation misbehaves | Reboot, choose the previous generation in the boot menu (it waits two seconds; any key stops the clock; if no menu appears, hold Space during start-up) |
| Want to undo permanently | `sudo nixos-rebuild switch --rollback`, then `git revert` the change |
| Greeter or session does not start | `Ctrl+Alt+F2` → log in on the console → `journalctl -b -u greetd`, `journalctl --user -b -u niri -u dms`; or boot the previous generation |
| No generation boots | Boot the NixOS installer USB and run the commands below |
| Boot menu missing / ESP damaged | From a working system or `nixos-enter`: `nixos-rebuild boot --install-bootloader --flake ~/nix-config#inspiron-7620` (touches only the Linux ESP, `nvme0n1p5`) |
| `/boot` full | Five generations take at most 0.3 of its 2 GiB, so look for something else there: `sudo du -ah /boot \| sort -h \| tail` |
| Filesystem errors | `sudo btrfs device stats /`, `sudo btrfs scrub status /` (scrub runs monthly) |

The Windows boot loader lives on its own ESP (`nvme0n1p1`) and is never modified by any of these
steps. The firmware boot order keeps systemd-boot first.

### Repairing from the installer

```sh
sudo mount /dev/nvme0n1p6 /mnt                      # btrfs top level is the root filesystem
sudo mount -o subvol=home /dev/nvme0n1p6 /mnt/home
sudo mount -o subvol=nix /dev/nvme0n1p6 /mnt/nix
sudo mount /dev/nvme0n1p5 /mnt/boot                 # Linux ESP only
sudo nixos-enter --root /mnt
ls -d /nix/var/nix/profiles/system-*-link           # pick a known-good generation <N>
# The boot menu gets only the newest 5, so make it the newest one first.
nix-env -p /nix/var/nix/profiles/system --set "$(readlink -f /nix/var/nix/profiles/system-<N>-link)"
/nix/var/nix/profiles/system/bin/switch-to-configuration boot
```
