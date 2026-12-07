{ pkgs, ... }:

{
  # Local Btrfs snapshots targeting the existing top-level `home` subvolume under subvolid=5 (`/`).
  # Local snapshots do not protect against SSD failure; pair with off-device Restic backups once provisioned.
  services.btrbk.instances.home = {
    onCalendar = "daily";
    snapshotOnly = true;

    settings = {
      snapshot_preserve_min = "2d";
      snapshot_preserve = "14d 4w";

      volume."/" = {
        snapshot_dir = ".snapshots";
        subvolume.home = { };
      };
    };
  };

  systemd.tmpfiles.rules = [
    "d /.snapshots 0750 root btrbk -"
  ];

  # Install Restic CLI now; keep automated backup timers inactive until the user provides an encrypted destination and secrets.
  environment.systemPackages = with pkgs; [
    restic
  ];
}
