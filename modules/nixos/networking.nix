{ pkgs, ... }:

{
  networking = {
    networkmanager.enable = true;
    firewall.enable = true;
  };

  # Use NixOS's setcap wrapper so mtr runs without sudo while keeping least privilege.
  programs.mtr.enable = true;

  # Offline network diagnostics only; do not enable associated server daemons.
  environment.systemPackages = with pkgs; [
    dig
    traceroute
    tcpdump
    nmap
    netcat-openbsd
    socat
    iperf3
    whois
    ldns
  ];
}
