{ lib, pkgs, ... }:

{
  boot = {
    # Track latest upstream stable Linux kernel line cleanly via nixpkgs.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      systemd-boot = {
        # Keep systemd-boot as default until Lanzaboote Secure Boot activation is explicitly approved.
        enable = lib.mkDefault true;
        # Retain sufficient boot menu entries on the 4 GiB ESP for safe generation rollbacks.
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
