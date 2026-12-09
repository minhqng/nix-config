_:

# Dell Inspiron 16 Plus 7620: Core i7-12700H, Iris Xe (ADL-P GT2), 3072x1920 16" panel,
# 40 GiB RAM, Goodix 27c6:639c fingerprint reader, Intel AX211. Windows 11 on its own ESP
# (nvme0n1p1-p4) is left untouched.
{
  imports = [
    ./hardware-configuration.nix
    ./storage.nix
    ../../modules/nixos
  ];

  networking.hostName = "inspiron-7620";

  workstation.user = {
    name = "minhqng";
    fullName = "Minh Quang Nguyen";
  };

  # First NixOS release installed on this machine. Never change it: it selects stateful
  # defaults (database formats, state directories), not the package versions in use.
  system.stateVersion = "26.11";
}
