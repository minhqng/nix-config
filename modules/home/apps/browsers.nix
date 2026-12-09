{ pkgs, ... }:

# Brave Origin is the default browser (system MIME defaults in desktop/default-apps.nix).
# Firefox is installed system-wide through programs.firefox (policies and preferences).
# Both run natively on Wayland, use VA-API, the portal file chooser and PipeWire
# screen sharing without extra flags.
{
  home.packages = [ pkgs.brave-origin ];
}
