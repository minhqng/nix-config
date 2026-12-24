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

  # A helper that runs for as long as the graphical session, with its environment (niri's
  # socket, PATH).
  sessionService =
    { description, command }:
    {
      Unit = {
        Description = description;
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        Requisite = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = command;
        Restart = "always"; # also when niri or udev ended the connection it reads
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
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

  # On Wayland what is copied belongs to the app it was copied in, and is gone when that
  # closes. This takes it over at once, as Windows and GNOME do. Dux keeps the history
  # (Super+V), but does not offer an entry again by itself. Not what a password manager marks
  # as a secret: that should be gone when the manager says so.
  services.wl-clip-persist = {
    enable = true;
    extraOptions = [
      "--all-mime-type-regex"
      "^(?!x-kde-passwordManagerHint).+"
    ];
  };

  systemd.user.services = {
    # Keeps the two halves of a split together, and places the browser windows that window
    # rules cannot name (pkgs/window-snap). The keys work without it.
    window-snap = sessionService {
      description = "Window splits";
      command = "${lib.getExe pkgs.workstation.window-snap} watch";
    };

    # Four fingers to the side place the window like Super+Left and Super+Right; a tap opens
    # the notification centre, as on Windows. Three fingers, and four up and down, are niri's.
    touchpad-gestures = sessionService {
      description = "Four-finger touchpad gestures";
      command = lib.escapeShellArgs [
        (lib.getExe pkgs.workstation.touchpad-gestures)
        "left=window-snap left"
        "right=window-snap right"
        "tap=dms ipc call notifications toggle"
      ];
    };

    # A notification for a drive that is plugged in, with a button that opens it.
    removable-drives = sessionService {
      description = "Notifications for removable drives";
      command = lib.getExe pkgs.workstation.removable-drives;
    };

    # The terminal's cursor trail rests while the laptop runs on its battery.
    terminal-power = sessionService {
      description = "Terminal effects by power source";
      command = lib.getExe pkgs.workstation.terminal-power;
    };

    # `display-mode mirror` holds Do Not Disturb as a short lease. Dux saves Do Not Disturb with
    # the session, so if the session ends while mirroring, the next start settles the lease,
    # which restores the user's own deadline. Skipped unless a lease was left.
    display-mode-settle = {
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
  };
}
