{ lib, pkgs, ... }:

# Brave Origin is the default browser (system MIME defaults in desktop/default-apps.nix).
# Firefox is installed system-wide through programs.firefox (policies and preferences).
# Both run natively on Wayland, use VA-API, the portal file chooser and PipeWire
# screen sharing without extra flags.
let
  # Two fingers to the side on the touchpad go back and forward, as in Firefox and as Brave
  # does on Windows. Chromium has this on Linux too, but switched off. The switch cannot go
  # into `commandLineArgs`: Chromium reads only the last --enable-features, and the package's
  # own carries VA-API decoding. So the feature joins that list; if the package stops passing
  # one, the build fails here instead of losing the gesture.
  list = "--enable-features=";
  brave-origin = pkgs.brave-origin.overrideAttrs (old: {
    preFixup =
      lib.throwIfNot (lib.hasInfix list old.preFixup)
        "brave-origin no longer passes ${list}: revisit TouchpadOverscrollHistoryNavigation in browsers.nix"
        (lib.replaceStrings [ list ] [ "${list}TouchpadOverscrollHistoryNavigation," ] old.preFixup);
  });
in
{
  home.packages = [ brave-origin ];
}
