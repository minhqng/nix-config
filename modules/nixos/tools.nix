{ pkgs, ... }:

{
  programs.git.enable = true;

  environment.systemPackages = with pkgs; [
    # Editors
    vim

    # Network and file transfer
    curl
    wget
    rsync

    # Filesystem administration
    btrfs-progs
    tree

    # Hardware inventory
    pciutils
    usbutils
    dmidecode

    # Storage diagnostics
    smartmontools
    nvme-cli
    efibootmgr

    # System monitoring
    btop

    # Structured data and search
    jq
    ripgrep
    fd
  ];
}
