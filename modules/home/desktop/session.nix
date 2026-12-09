{ config, ... }:

let
  sessionVariables = {
    # Read by Dux Shell (terminal actions) and by tools that open terminals or URLs.
    TERMINAL = "ghostty";
    BROWSER = "brave-origin";
  };
in
{
  xdg = {
    enable = true;

    userDirs = {
      enable = true;
      createDirectories = true;
      # Keys are wrapped as XDG_<KEY>_DIR (Home Manager >= 26.05 state version).
      extraConfig.SCREENSHOTS = "${config.home.homeDirectory}/Pictures/Screenshots";
    };

    # system-config-printer's tray applet would duplicate Dux Shell's printer status and
    # notifications; its XDG autostart entry is hidden for this user.
    configFile."autostart/print-applet.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Print Queue Applet
      Hidden=true
    '';
  };

  home.sessionVariables = sessionVariables;
  # User services (Dux Shell runs as dms.service) receive them through environment.d.
  systemd.user.sessionVariables = sessionVariables;
}
