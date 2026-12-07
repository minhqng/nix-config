{ pkgs, ... }:

{
  services.printing = {
    enable = true;
    listenAddresses = [ "localhost:631" ];
    allowFrom = [ "localhost" ];
    browsing = false;
    defaultShared = false;
    openFirewall = false;
  };

  # Local-network IPP/AirScan (.local) mDNS discovery without advertising host services.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.sane-airscan ];
  };

  # Shared graphical CUPS administration utility for both NUN and GNOME.
  programs.system-config-printer.enable = true;
}
