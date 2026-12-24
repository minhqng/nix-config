{
  lib,
  writeShellApplication,
  dconf,
}:

# `dark` or `light`, as the desktop is now, for programs that bring colours of their own. Dux
# writes "default" for light mode, so everything that is not dark is light, as Ghostty and the
# settings portal see it. (dconf, because gsettings needs a schema, which it does not find when a
# key of niri or the console starts it.)
writeShellApplication {
  name = "desktop-mode";
  runtimeInputs = [ dconf ];
  text = ''
    case $(dconf read /org/gnome/desktop/interface/color-scheme 2>/dev/null) in
      *dark*) echo dark ;;
      *) echo light ;;
    esac
  '';
  meta = {
    description = "Says whether the desktop is dark or light";
    platforms = lib.platforms.linux;
  };
}
