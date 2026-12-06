{ ... }:

{
  imports = [
    ./hardware-configuration.nix

    ../../modules/nixos/boot.nix
    ../../modules/nixos/storage.nix
    ../../modules/nixos/memory.nix
    ../../modules/nixos/nix.nix
    ../../modules/nixos/tools.nix
    ../../modules/nixos/fonts.nix
    ../../modules/nixos/keyring.nix
    ../../modules/nixos/input-method.nix
    ../../modules/nixos/home-manager.nix
    ../../modules/nixos/hardware
  ];

  home-manager.users.minhqng = import ../../home/minhqng;

  # Enable the Fcitx5-Lotus uinput helper instance for minhqng.
  systemd.targets.multi-user.wants = [ "fcitx5-lotus-server@minhqng.service" ];

  networking = {
    hostName = "inspiron-7620";
    networkmanager.enable = true;
  };

  time.timeZone = "Asia/Ho_Chi_Minh";

  i18n = {
    defaultLocale = "en_US.UTF-8";

    extraLocaleSettings = {
      LC_ADDRESS = "vi_VN";
      LC_IDENTIFICATION = "vi_VN";
      LC_MEASUREMENT = "vi_VN";
      LC_MONETARY = "vi_VN";
      LC_NAME = "vi_VN";
      LC_NUMERIC = "vi_VN";
      LC_PAPER = "vi_VN";
      LC_TELEPHONE = "vi_VN";
      LC_TIME = "vi_VN";
    };
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.users.minhqng = {
    isNormalUser = true;
    description = "Minh Quang Nguyen";

    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  programs.firefox.enable = true;

  nixpkgs.config.allowUnfree = true;

  system.stateVersion = "26.11";
}
