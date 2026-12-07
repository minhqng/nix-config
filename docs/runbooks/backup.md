# Backup, Snapshots & Restore Runbook

## 1. Local Snapshots (`btrbk`)

[`modules/nixos/backup.nix`](../../modules/nixos/backup.nix) configures `services.btrbk.instances.home` daily on `/dev/nvme0n1p6`:

- **Source**: `/home` (`subvolid=256`, directly under Btrfs subvolid 5 `/`)
- **Snapshot destination**: `/.snapshots/home.<timestamp>` (read-only)
- **Retention**: `snapshot_preserve_min = 2d`, `snapshot_preserve = 14d 4w`
- **Important**: Whole-subvolume Btrfs snapshots do not exclude individual high-churn files (browser SQLite WALs, container layers, VM images) and do **not** protect against SSD hardware failure or accidental `btrfs` corruption. (`/nix` and `/` are excluded by design since they are declaratively rebuilt.)

Verify snapshot status / run manually:

```bash
sudo systemctl status btrbk-home.timer btrbk-home.service
sudo btrfs subvolume list /.snapshots
```

Selective file restoration (avoid blanket full-home rollback):

```bash
cp -a /.snapshots/home.<timestamp>/<relative-path> /home/minhqng/<relative-path>
```

## 2. Encrypted Off-Device Backups (`restic`)

`restic` CLI (`0.20.0`) is installed; automated timers remain inactive until an external destination (USB SSD / encrypted S3 / SFTP repo) and passphrase file are provisioned outside Git.

When provisioning a systemd/Restic backup job:
1. Store the repository password file at `/root/.config/restic/password` (`chmod 0600`) and repository URL at `/root/.config/restic/repo`.
2. **Mountpoint safety guard**: For removable drives (e.g., `/mnt/backup`), add systemd `Unit.ConditionPathIsMountPoint = "/mnt/backup";` (and `RequiresMountsFor`) so Restic never writes silently into an unmounted local root directory.
3. **Include paths**: `~/Documents`, `~/Projects`, `~/.config/mozilla`, `~/.config/BraveSoftware`, `~/.local/share/keyrings`, `~/.local/share/fcitx5`, `~/.local/share/fonts/private`, `~/.config/Code/User`, `~/.config/antigravity`, `~/.ssh`, `~/.gnupg`, `~/Pictures`.
4. **Exclude patterns**: `--exclude-caches`, `**/.cache`, `~/.local/share/containers`, `~/.local/share/Trash`, `**/node_modules`, `**/.venv`, `**/target`, `~/.android/avd`.
5. **Retention & check policy**: `--keep-daily 7 --keep-weekly 4 --keep-monthly 6`, monthly `restic check --read-data-subset=10%`, and periodic test restores into a staging directory.

## 3. Application-Consistent Backups

- **Browsers**: Close Firefox/Brave Origin before cold Restic runs or rely on native sync/SQLite `.backup` if copying live profiles.
- **Databases**: Export logical dumps (`pg_dump` / `sqlite3 .backup`) inside containers/projects rather than trusting raw live file copies.
- **libvirt VMs**: Shut down guests (`virsh shutdown <vm>`) and save `virsh dumpxml <vm>` alongside disk images before archiving.
- **Containers**: Back up named persistent volumes / bind mounts cleanly while containers are stopped or quiesced.
