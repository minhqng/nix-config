{ pkgs, ... }:

# niri is the only compositor and the only graphical session on this machine.
# The nixpkgs module provides the session file, niri.service/niri-session systemd
# integration, gnome-keyring, the portal set (gnome for screencast, gtk fallback) and
# polkit/dconf/graphical-desktop wiring. Per-user configuration lives in Home Manager.
{
  programs.niri = {
    enable = true;
    # Dux Files is the file chooser and FileManager1. This keeps Nautilus off the portal and
    # D-Bus services; Papers' Nautilus extension still brings its package into the closure.
    useNautilus = false;
  };

  environment = {
    systemPackages = with pkgs; [
      # niri >= 25.08 starts xwayland-satellite on demand for X11 clients when it is on PATH.
      xwayland-satellite
      wl-clipboard
      # Output mirroring for presentations (niri has no built-in mirroring).
      wl-mirror
      # The window keys (Super+arrows and others in niri.kdl).
      workstation.window-snap
    ];

    sessionVariables = {
      # nixpkgs' Chromium/Electron wrappers switch to native Wayland (Ozone) with this set.
      NIXOS_OZONE_WL = "1";
      # Java AWT under a non-reparenting X11 window manager (xwayland-satellite).
      _JAVA_AWT_WM_NONREPARENTING = "1";
    };
  };
}
