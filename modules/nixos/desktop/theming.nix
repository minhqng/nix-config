{ lib, pkgs, ... }:

# Toolkit integration so GTK, libadwaita, Qt and Electron apps follow Dux Shell's
# dark/light mode and the Mineral Jade palette (rendered by Dux's matugen templates, see
# modules/home/desktop/dux.nix), with one cursor and icon set.
#
# Ownership: these are *system defaults* (dconf system database, qt5ct/qt6ct). Dux Shell
# writes the user's own choices on top (dconf user database, ~/.config/gtk-*/,
# ~/.config/qt*ct/), so nothing here fights the Settings GUI.
let
  inherit (import ../../theme/mineral-jade.nix) fonts;
in
{
  qt = {
    enable = true;
    # qt5ct/qt6ct read the colour scheme Dux generates ("Apply Qt colors").
    platformTheme = "qt5ct";
  };

  environment.systemPackages = with pkgs; [
    adw-gtk3 # libadwaita look for GTK3 apps; Dux toggles adw-gtk3 / adw-gtk3-dark
    adwaita-icon-theme
    gnome-themes-extra
    glib # gsettings CLI, used by Dux to set GTK preferences
  ];

  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          gtk-theme = "adw-gtk3-dark";
          # Until Dux applies the Dux Icons pack it generates per user (dux.nix in
          # modules/home), which inherits this theme for the icons it does not draw.
          icon-theme = "Adwaita";
          # Closest libadwaita accent to jade, for apps that ignore the generated colours.
          accent-color = "teal";
          cursor-theme = "Adwaita";
          cursor-size = lib.gvariant.mkInt32 24;
          font-name = "${fonts.sans} 11";
          document-font-name = "Noto Serif 11";
          monospace-font-name = "${fonts.mono} 11";
          font-antialiasing = "grayscale";
          font-hinting = "slight";
          clock-format = "24h";
          enable-hot-corners = false;
        };
        "org/gnome/desktop/wm/preferences" = {
          # niri draws no title bars; client-side decorations keep only the close button.
          button-layout = "appmenu:close";
        };
        "org/gnome/desktop/privacy" = {
          remember-recent-files = true;
          recent-files-max-age = lib.gvariant.mkInt32 30;
        };
        "org/gtk/settings/file-chooser" = {
          sort-directories-first = true;
          clock-format = "24h";
        };
        "org/gtk/gtk4/settings/file-chooser" = {
          sort-directories-first = true;
        };
      };
    }
  ];
}
