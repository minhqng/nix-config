{ lib, ... }:

# XDG desktop portal routing for the niri session (xdg-desktop-portal-niri.conf).
#
# Base routing comes from the nixpkgs niri module:
#   default      gnome, gtk  ScreenCast/Screenshot/RemoteDesktop via niri's Mutter-compatible
#                            D-Bus API (full-screen + window sharing in browsers, Zoom, OBS);
#                            Settings (dark/light) via gsettings, which Dux keeps in sync
#   Access       gtk
#   Notification gtk         forwards to org.freedesktop.Notifications, i.e. Dux Shell
#   Secret       gnome-keyring
#
# Override owned here: open/save dialogs use Dux Files, falling back to the GTK dialog if
# dfiles is unavailable (for example while the user service restarts after an update).
{
  xdg.portal = {
    enable = true;
    config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
      "dfiles"
      "gtk"
    ];
  };
}
