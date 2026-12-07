{ pkgs, ... }:

{
  system.nixos.tags = [ "GNOME" ];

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

    udev.packages = [ pkgs.fcitx5-lotus ];
  };

  # Curate redundant defaults; retain gnome-weather plus gnome-console, gnome-system-monitor,
  # and papers as conditional fallbacks until Ghostty, Mission Center, and PdfCraft pass runtime acceptance.
  environment.gnome.excludePackages = with pkgs; [
    decibels
    epiphany
    gnome-calendar
    gnome-connections
    gnome-contacts
    gnome-maps
    gnome-music
    gnome-tour
    showtime
  ];

  # GNOME Mutter exposes text-input-v3 only (no zwp_input_method_v2 or zwp_virtual_keyboard_v1),
  # so retain IM modules and the isolated uinput helper strictly in the GNOME profile.
  i18n.inputMethod.fcitx5.waylandFrontend = false;

  hardware.uinput.enable = true;

  users.users.uinput_proxy = {
    isSystemUser = true;
    group = "input";
  };

  systemd = {
    packages = [ pkgs.fcitx5-lotus ];
    targets.multi-user.wants = [ "fcitx5-lotus-server@minhqng.service" ];
  };

  home-manager.users.minhqng.imports = [
    ../modules/home/desktop/gnome.nix
  ];
}
