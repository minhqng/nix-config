{ lib, pkgs, ... }:

{
  boot = {
    # Track latest upstream stable Linux kernel line cleanly across NUN and GNOME via nixpkgs.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      systemd-boot = {
        # Keep systemd-boot as default until Lanzaboote Secure Boot activation is explicitly approved.
        enable = lib.mkDefault true;
        configurationLimit = 5;
      };

      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };

      timeout = 3;
    };
  };
}
