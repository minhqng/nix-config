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

  # Graphical CUPS administration utility.
  programs.system-config-printer.enable = true;
}
