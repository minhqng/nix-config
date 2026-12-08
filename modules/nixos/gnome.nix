{ pkgs, ... }:

{
  services = {
    displayManager.gdm.enable = true;
    desktopManager.gnome.enable = true;

    # Disable unused background server/extension services while preserving core GNOME session functionality.
    gnome = {
      gnome-browser-connector.enable = false;
      gnome-remote-desktop.enable = false;
      gnome-user-share.enable = false;
      rygel.enable = false;
    };
  };

  # Curate redundant GNOME defaults; retain gnome-weather while Ghostty, Mission Center, and PdfCraft replace Console, System Monitor, and Papers.
  environment.gnome.excludePackages = with pkgs; [
    decibels
    epiphany
    gnome-calendar
    gnome-connections
    gnome-console
    gnome-contacts
    gnome-maps
    gnome-music
    gnome-system-monitor
    gnome-tour
    papers
    showtime
  ];
}
