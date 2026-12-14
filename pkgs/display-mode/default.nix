{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  jq,
  libnotify,
  util-linux,
  wl-mirror,
}:

# `niri`, `dms` and `systemctl` are deliberately taken from the session PATH: their IPC
# must match the running compositor, shell and user manager, not a pinned copy.
let
  script = writeShellApplication {
    name = "display-mode";
    runtimeInputs = [
      jq
      libnotify
      util-linux # flock
      wl-mirror
    ];
    text = builtins.readFile ./display-mode.sh;
  };

  entry =
    mode: name: comment:
    makeDesktopItem {
      name = "display-mode-${mode}";
      desktopName = name;
      genericName = "Display mode";
      inherit comment;
      exec = "display-mode ${mode}";
      icon = "video-display";
      categories = [
        "Settings"
        "HardwareSettings"
      ];
      keywords = [
        "display"
        "monitor"
        "projector"
        "presentation"
        "hdmi"
        "mirror"
        "duplicate"
      ];
    };
in
symlinkJoin {
  name = "display-mode";
  paths = [
    script
    (entry "menu" "Display Mode" "Choose how external displays are used (Super+P)")
    (entry "mirror" "Mirror Displays" "Show the laptop screen on the external display")
    (entry "extend" "Extend Displays" "Use the external display as a separate desktop area")
    (entry "external" "External Display Only" "Turn the laptop panel off")
    (entry "internal" "Laptop Panel Only" "Turn external displays off")
  ];
  meta = {
    description = "Presentation and multi-monitor modes (mirror/extend) for niri";
    mainProgram = "display-mode";
    platforms = lib.platforms.linux;
  };
}
