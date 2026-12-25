{ config, pkgs, ... }:

# Printing: CUPS (localhost only) with driverless IPP Everywhere / AirPrint discovery via
# Avahi, plus classic drivers for older devices. Dux Shell's printer panel manages queues
# through cups-pk-helper, which the CUPS module installs. Scanning: SANE with eSCL/WSD
# (sane-airscan, which the ipp-usb module adds).
{
  services = {
    printing = {
      enable = true;
      # Driverless queues for discovered IPP printers appear automatically.
      browsed.enable = true;
      # cups-filters (driverless, PDF pipeline) is always included by the module.
      drivers = [ pkgs.gutenprint ];
      # Do not share local printers.
      browsing = false;
      defaultShared = false;
      listenAddresses = [ "localhost:631" ];
    };

    ipp-usb.enable = true; # USB printers/scanners that speak IPP-over-USB
  };

  hardware.sane = {
    enable = true;
    # sane-airscan replaces the older, slower escl backend.
    disabledDefaultBackends = [ "escl" ];
  };

  # Driver selection / PPD fallback beyond Dux's panel, plus its D-Bus mechanism and the
  # udev-triggered configuration of newly plugged USB printers.
  programs.system-config-printer.enable = true;

  environment.systemPackages = [ pkgs.simple-scan ];

  # Accessing scanners requires the scanner/lp groups (granted in core/users.nix).
  assertions = [
    {
      assertion = config.services.avahi.enable && config.services.avahi.nssmdns4;
      message = "Printer and scanner discovery requires Avahi with nss-mdns.";
    }
  ];
}
