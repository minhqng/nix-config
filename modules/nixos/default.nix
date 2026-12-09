{
  # Host-independent NixOS modules. Hosts import this directory and set the
  # `workstation.*` identity options plus their hardware-configuration.nix.
  imports = [
    ./core/workstation.nix
    ./core/nixpkgs.nix
    ./core/home-manager.nix
    ./core/boot.nix
    ./core/nix.nix
    ./core/locale.nix
    ./core/users.nix
    ./core/security.nix
    ./core/tools.nix

    ./hardware/platform.nix
    ./hardware/graphics.nix
    ./hardware/audio.nix
    ./hardware/power.nix
    ./hardware/fingerprint.nix
    ./hardware/peripherals.nix

    ./desktop/niri.nix
    ./desktop/dux.nix
    ./desktop/greeter.nix
    ./desktop/portals.nix
    ./desktop/theming.nix
    ./desktop/fonts.nix
    ./desktop/input-method.nix
    ./desktop/applications.nix
    ./desktop/default-apps.nix

    ./services/networking.nix
    ./services/printing.nix
    ./services/containers.nix
    ./services/memory.nix
    ./services/backup.nix
  ];
}
