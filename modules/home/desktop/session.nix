{
  config,
  lib,
  pkgs,
  ...
}:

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

  # `display-mode mirror` holds Do Not Disturb as a short lease. Dux saves Do Not Disturb with
  # the session, so if the session ends while mirroring, the next start settles the lease,
  # which restores the user's own deadline. Skipped unless a lease was left.
  systemd.user.services.display-mode-settle = {
    Unit = {
      Description = "Settle the Do Not Disturb left by an interrupted display mirror";
      ConditionPathExists = "%S/display-mode/dnd-lease";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "dms.service"
      ];
      Requisite = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.workstation.display-mode} settle";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
