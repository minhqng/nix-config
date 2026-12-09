{
  config,
  lib,
  pkgs,
  ...
}:

# Tier 2 of docs/backup-and-recovery.md (tier 1, local btrfs snapshots, is part
# of the host storage layout): restic, encrypted and deduplicated off-device backups of user
# data and the small amount of system state that is not declarative. Disabled until a
# repository and password exist outside Git; then one option enables it.
let
  cfg = config.workstation.backup.offsite;
  home = "/home/${config.workstation.user.name}";
in
{
  options.workstation.backup.offsite = {
    enable = lib.mkEnableOption "scheduled restic backups to an off-device repository";

    repositoryFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/restic/repository";
      description = "Root-only file containing the restic repository URL (kept out of Git).";
    };

    passwordFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/restic/password";
      description = "Root-only file containing the repository password (kept out of Git).";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional root-only file with backend credentials (S3/B2/SFTP variables).";
    };

    requiredMountPoint = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/run/media/backup";
      description = ''
        For a repository on a removable drive: skip the run unless this path is a mounted
        filesystem, so restic never writes into an empty directory on the system disk.
      '';
    };
  };

  config = lib.mkMerge [
    { environment.systemPackages = [ pkgs.restic ]; }

    (lib.mkIf cfg.enable {
      services.restic.backups.offsite = {
        inherit (cfg) repositoryFile passwordFile environmentFile;
        initialize = false; # `restic init` is a deliberate, documented first step
        paths = [
          home
          # Imperative system state worth keeping: Wi-Fi/VPN profiles, Bluetooth pairings,
          # printer queues, fingerprint metadata.
          "/etc/NetworkManager/system-connections"
          "/var/lib/bluetooth"
          "/var/lib/cups"
          "/var/lib/fprint"
        ];
        exclude = [
          "${home}/.cache"
          "${home}/.local/share/Trash"
          "${home}/.local/share/containers" # Podman images/volumes: rebuildable
          "${home}/.local/share/docker"
          "${home}/.var/app/*/cache"
          "${home}/Downloads"
          "**/node_modules"
          "**/.venv"
          "**/target"
          "**/.direnv"
          "**/result"
          "${home}/.android/avd"
        ];
        extraBackupArgs = [
          "--exclude-caches"
          "--one-file-system"
        ];
        pruneOpts = [
          "--keep-daily 7"
          "--keep-weekly 4"
          "--keep-monthly 6"
        ];
        runCheck = true;
        checkOpts = [ "--read-data-subset=10%" ];
        timerConfig = {
          OnCalendar = "daily";
          Persistent = true;
          RandomizedDelaySec = "1h";
        };
        inhibitsSleep = true;
      };

      systemd.services.restic-backups-offsite.unitConfig = lib.mkIf (cfg.requiredMountPoint != null) {
        ConditionPathIsMountPoint = cfg.requiredMountPoint;
        RequiresMountsFor = cfg.requiredMountPoint;
      };
    })
  ];
}
