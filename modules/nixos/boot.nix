{ lib, pkgs, ... }:

{
  boot = {
    # Track latest upstream stable Linux kernel line cleanly across NUN and GNOME via nixpkgs.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      systemd-boot = {
        # Keep systemd-boot as default until Lanzaboote Secure Boot activation is explicitly approved.
        enable = lib.mkDefault true;
        # Retain sufficient boot menu entries so Generation 10 stays directly bootable across updates.
        configurationLimit = 10;
      };

      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };

      timeout = 3;
    };
  };
}
