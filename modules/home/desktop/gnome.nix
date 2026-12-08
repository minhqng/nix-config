{ lib, ... }:

{
  # Keep GNOME user state unmanaged by Home Manager dconf rules so existing user preferences
  # are preserved across upgrades and rebuilds without unintended key resets.
  #
  # Deliberate application-level exception: Ghostty shares the Mineral Jade visual identity
  # from modules/home/terminal.nix across NUN and GNOME, while NUN services/compositor/portals
  # stay strictly excluded from GNOME. Without compositor blur in Mutter, GNOME uses higher
  # opacity (0.96) and disables Wayland background blur requests.
  programs.ghostty.settings = {
    background-opacity = lib.mkOverride 900 0.96;
    background-blur = lib.mkOverride 900 false;
  };
}
