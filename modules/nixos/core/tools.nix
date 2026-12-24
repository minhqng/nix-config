{ config, pkgs, ... }:

{
  # System-level tools needed for administration and recovery even when the user
  # profile is broken. Interactive developer tooling lives in Home Manager. One tool for each
  # job: Dux GOP is the system monitor (`dgop top`, also on a console) and shows how full the
  # disks are (`dgop disk`), nano is the terminal's editor, Disk Usage Analyzer finds what
  # takes the space (on a console: `du -xh -d 1 | sort -h`).
  programs = {
    git.enable = true;
    mtr.enable = true; # setcap wrapper, no sudo needed
  };

  documentation = {
    man = {
      enable = true;
      cache.enable = true;
    };
    info.enable = true;
  };

  environment.systemPackages = with pkgs; [
    # Documentation
    man-pages
    man-pages-posix

    # General administration
    nano
    wget
    file
    tree
    jq
    pv
    lsof
    psmisc

    # Storage and recovery
    btrfs-progs
    compsize
    parted
    gptfdisk
    dosfstools
    exfatprogs
    ntfs3g
    cryptsetup
    smartmontools
    nvme-cli

    # Archives
    zip
    unzip
    _7zz # `7zz`: 7-Zip's own Linux build; p7zip continues the 2016 p7zip port
    zstd

    # Hardware inventory and diagnostics
    pciutils
    usbutils
    dmidecode
    lm_sensors
    powertop
    config.boot.kernelPackages.turbostat
    intel-gpu-tools
    libva-utils
    vulkan-tools
    mesa-demos
    wayland-utils
    drm_info
    v4l-utils
    alsa-utils
    libinput
    ddcutil

    # Networking diagnostics; routes are traced with mtr (above) or iputils' tracepath
    dig
    tcpdump
    iw
    ethtool
    nmap

    # Nix inspection
    nvd
    nix-tree
    nix-output-monitor
  ];
}
