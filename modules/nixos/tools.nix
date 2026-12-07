{ pkgs, ... }:

{
  # Keep system-level Git installed for recovery; user Git config lives in Home Manager with package = null.
  programs.git.enable = true;

  # Preserve manual and info documentation for offline troubleshooting and LFCS study.
  documentation = {
    man = {
      enable = true;
      cache.enable = true;
    };

    info.enable = true;
  };

  # Core NixOS default tools (`coreutils`, `findutils`, `gnugrep`, `gnused`, `gawk`, `curl`,
  # `less`, `rsync`, `strace`, `iproute2`, `iputils`, `tar`, `gzip`, `bzip2`, `xz`, `zstd`, `acl`, `attr`)
  # are retained from environment.corePackages / defaultPackages without duplication.
  environment.systemPackages = with pkgs; [
    # Documentation
    man-pages
    man-pages-posix

    # Editors and general administration
    vim
    nano
    wget
    file
    tree
    jq
    yq-go
    moreutils
    pv
    openssl
    gnupg

    # Process, inspection, and performance (on-demand diagnostics, no persistent collectors)
    btop
    htop
    iotop
    sysstat
    lsof
    smem
    perf
    stress-ng
    psmisc

    # Storage and recovery (networking/backup/graphics/platform tools live in their dedicated modules)
    btrfs-progs
    parted
    gptfdisk
    e2fsprogs
    dosfstools
    exfatprogs
    ntfs3g
    xfsprogs
    lvm2
    cryptsetup
    smartmontools
    nvme-cli
    efibootmgr
    ncdu
    testdisk

    # Archives and compression
    zip
    unzip
    _7zz
    lz4
    libarchive

    # Hardware inventory and GPU monitor
    pciutils
    usbutils
    dmidecode
    hwinfo
    nvtop

    # Nix inspection and binary diagnostics
    nix-tree
    nix-output-monitor
    nvd
    patchelf
    binutils
    pax-utils

    # Search
    ripgrep
    fd
  ];
}
