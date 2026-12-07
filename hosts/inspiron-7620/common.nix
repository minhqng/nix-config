{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  unfreePackageNames = [
    "android-studio"
    "vscode"
    "vscode-extension-MS-python-vscode-pylance"
    "zoom"
  ];
in
{
  imports = [
    ./hardware-configuration.nix

    ../../modules/nixos/boot.nix
    ../../modules/nixos/secure-boot.nix
    ../../modules/nixos/storage.nix
    ../../modules/nixos/memory.nix
    ../../modules/nixos/nix.nix
    ../../modules/nixos/tools.nix
    ../../modules/nixos/fonts.nix
    ../../modules/nixos/networking.nix
    ../../modules/nixos/printing.nix
    ../../modules/nixos/keyring.nix
    ../../modules/nixos/input-method.nix
    ../../modules/nixos/home-manager.nix
    ../../modules/nixos/containers.nix
    ../../modules/nixos/virtualization.nix
    ../../modules/nixos/backup.nix
    ../../modules/nixos/hardware
  ];

  home-manager.users.minhqng = import ../../home/minhqng;

  networking.hostName = "inspiron-7620";

  time.timeZone = "Asia/Ho_Chi_Minh";

  # English-only system/application locale without Vietnamese LC_* overrides.
  i18n.defaultLocale = "en_US.UTF-8";

  services = {
    xserver.xkb = {
      layout = "us";
      variant = "";
    };

    pulseaudio.enable = false;

    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };

  security.rtkit.enable = true;

  users.users.minhqng = {
    isNormalUser = true;
    uid = 1000;
    description = "Minh Quang Nguyen";

    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
      "libvirtd"
    ];
  };

  programs = {
    firefox.enable = true;
    zoom-us.enable = true;
  };

  # Ensure x86_64 host platform and explicit unfree allowlist apply uniformly across parent and non-inherited specialisations.
  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
    config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) unfreePackageNames;
  };

  system = {
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
    stateVersion = "26.11";
  };

  # Guard baseline cross-desktop invariants directly at evaluation time.
  assertions = [
    {
      assertion = !config.services.openssh.enable;
      message = "OpenSSH server must remain disabled by default.";
    }
    {
      assertion = !builtins.elem "input" config.users.users.minhqng.extraGroups;
      message = "Normal user minhqng must not be added to the broad input group.";
    }
  ];
}
