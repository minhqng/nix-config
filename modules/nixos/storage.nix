_:

let
  btrfsMountOptions = [
    "compress=zstd:3"
    "noatime"
    "discard=async"
  ];
in
{
  fileSystems = {
    "/".options = btrfsMountOptions;
    "/home".options = btrfsMountOptions;
    "/nix".options = btrfsMountOptions;
  };

  # A single filesystem-wide scrub covers the root, home, and nix subvolumes on /dev/nvme0n1p6.
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };
}
