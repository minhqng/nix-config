{ lib, ... }:

{
  boot.loader = {
    systemd-boot = {
      # Keep systemd-boot as default until Lanzaboote Secure Boot activation is explicitly approved.
      enable = lib.mkDefault true;
      configurationLimit = 10;
    };

    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };

    timeout = 3;
  };
}
