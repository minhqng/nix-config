{ pkgs, ... }:

# NetworkManager owns every link (Wi-Fi, Ethernet, USB tethering, VPN); Dux Shell is its
# UI and its secret agent. systemd-resolved provides per-link and split DNS for VPNs.
# Avahi owns mDNS/DNS-SD (printer and scanner discovery), so resolved's mDNS stays off.
{
  networking.networkmanager = {
    enable = true;
    # Dux imports .ovpn (OpenVPN) and .conf (WireGuard, native in NM) profiles.
    plugins = with pkgs; [
      networkmanager-openvpn
      networkmanager-openconnect # Cisco AnyConnect, GlobalProtect, Pulse/Ivanti, Fortinet
    ];
    # Notices networks that want a sign-in page first (hotel, campus): Dux then offers "Log in
    # to network". Without an address NetworkManager never looks. GNOME's check, every five
    # minutes; the reply is the text NetworkManager expects by default.
    settings.connectivity.uri = "http://nmcheck.gnome.org/check_network_status.txt";
  };

  # No modem in this machine. The NetworkManager module installs ModemManager, and GeoClue
  # (desktop/dux.nix) would start it at every sign-in to ask it for a position.
  networking.modemmanager.enable = false;

  services = {
    resolved = {
      enable = true;
      settings.Resolve = {
        MulticastDNS = false;
        LLMNR = false;
      };
    };

    avahi = {
      enable = true;
      nssmdns4 = true;
      # Publishing stays as the ipp-usb module configures it. ipp-usb advertises USB IPP
      # printers and scanners on the loopback interface for CUPS and sane-airscan; the
      # module also turns publishing on in general, so Avahi announces this machine's
      # `<host name>.local` on every network, and user programs may publish services.
      openFirewall = true;
    };
  };

  environment.systemPackages = [
    # Advanced connection editing (802.1X certificates, static addressing, proxies, VPN
    # options) without nm-applet, whose autostart entry would add a competing secret agent.
    pkgs.workstation.nm-connection-editor
  ];
}
