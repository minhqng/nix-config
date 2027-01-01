{ pkgs, ... }:

# NetworkManager owns every link (Wi-Fi, Ethernet, USB tethering, VPN); Dux Shell is its
# UI and its secret agent. systemd-resolved provides per-link and split DNS for VPNs.
# Avahi owns mDNS/DNS-SD (printer and scanner discovery), so resolved's mDNS stays off.
{
  networking.networkmanager = {
    enable = true;
    # A scan delays everything on the air by 30 to 110 ms for some seconds. Below -70 dBm
    # NetworkManager has wpa_supplicant scan every 30 seconds for a better access point of the same
    # network, also where it knows of only one, as at home. At -68 dBm the link still carries
    # 220 Mbit/s, so the search now starts at -80. Networks with several known access points and
    # 802.1X ones keep their own rule (-65). NetworkManager has no setting for this; when its
    # source no longer has the old value, the build fails here.
    package = pkgs.networkmanager.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/core/supplicant/nm-supplicant-config.c \
          --replace-fail '"simple:30:-70:86400"' '"simple:30:-80:86400"'
      '';
    });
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

  # How this machine sends (for a download the other side decides).
  boot.kernel.sysctl = {
    # While a connection speeds up, CUBIC, the kernel's default, takes a longer delay for a full
    # line and then hardly grows any more (HyStart). On Wi-Fi one scan is enough for that: 10 of 66
    # uploads to Frankfurt and Los Angeles stuck at 5 to 31 Mbit/s, and none of 48 with BBR. The
    # price is a few percent to a server nearby, where 60 MB went at 173 instead of 185 Mbit/s. The
    # kernel loads the module by itself, and since Linux 4.13 BBR needs no `fq` queue.
    "net.ipv4.tcp_congestion_control" = "bbr";
    # The smallest, the first and the largest send buffer of a connection; only the last differs
    # from the kernel's (4 MiB), with which 100 MB to Frankfurt, 200 ms away, waited for room half
    # of the time. 16 MiB are enough for 250 Mbit/s over 250 ms: 8 MB under way, and as much again
    # for the kernel's bookkeeping.
    "net.ipv4.tcp_wmem" = "4096 16384 16777216";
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
