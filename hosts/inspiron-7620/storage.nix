{ lib, pkgs, ... }:

# Disk layout of this machine (nvme0n1p6, btrfs): top level (subvolid 5) is `/`, with
# `home` and `nix` subvolumes. Mount options apply filesystem-wide (the first mount wins),
# so they are set identically on every btrfs mount; compression affects new writes only.
let
  btrfsOptions = [
    "compress=zstd:1" # best throughput/ratio balance on NVMe (Fedora's default)
    "noatime"
    # Continuous TRIM of freed extents. NixOS's weekly fstrim timer stays on (its default):
    # it also trims the ESP, which is mounted without discard.
    "discard=async"
  ];
in
{
  fileSystems = {
    "/".options = btrfsOptions;
    "/home".options = btrfsOptions;
    "/nix".options = btrfsOptions;
  };

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    # One scrub covers the whole device (all subvolumes).
    fileSystems = [ "/" ];
  };

  # Tier 1 of docs/backup-and-recovery.md: hourly read-only snapshots of /home on
  # the same disk (fast undo of deletions and overwrites; not a backup).
  #
  # The btrbk module runs as an unprivileged user that calls btrfs through sudo, but sudo
  # is executable by wheel members only (core/security.nix). This instance only takes
  # local snapshots, so it runs as root with the plain btrfs backend instead.
  services.btrbk.instances.home = {
    onCalendar = "hourly";
    snapshotOnly = true;
    settings = {
      backend = "btrfs-progs";
      snapshot_preserve_min = "6h";
      snapshot_preserve = "48h 14d 4w";
      volume."/" = {
        snapshot_dir = ".snapshots";
        subvolume.home = { };
      };
    };
  };

  systemd.services.btrbk-home = {
    path = [ pkgs.btrfs-progs ];
    serviceConfig = {
      User = lib.mkForce "root";
      Group = lib.mkForce "root";
    };
  };

  # Open to look through, so that one's own files come back without sudo ("Previous Versions"
  # in the launcher). Each home directory in a snapshot keeps its own 0700.
  systemd.tmpfiles.rules = [ "d /.snapshots 0755 root btrbk -" ];
}
