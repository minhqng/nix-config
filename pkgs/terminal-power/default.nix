{
  lib,
  writeShellApplication,
  glib,
}:

# `busctl` is taken from the session PATH: it belongs to the running systemd.
writeShellApplication {
  name = "terminal-power";
  runtimeInputs = [ glib ]; # gdbus
  text = builtins.readFile ./terminal-power.sh;
  meta = {
    description = "Switches Ghostty's cursor trail off while on battery";
    platforms = lib.platforms.linux;
  };
}
