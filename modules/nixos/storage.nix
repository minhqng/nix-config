{ ... }:

let
  btrfsMountOptions = [
    "compress=zstd:3"
    "noatime"
    "discard=async"
  ];
in
{
  fileSystems."/".options = btrfsMountOptions;

  fileSystems."/home".options = btrfsMountOptions;

  fileSystems."/nix".options = btrfsMountOptions;
}
