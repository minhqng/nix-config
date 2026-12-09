{ config, ... }:

let
  user = config.workstation.user.name;
in
{
  # Dux Greeter on greetd, rendered by a locked-down niri instance (no keybinds, no
  # spawn actions; see dux-greeter core/internal/launcher NiriGreeterConfig).
  services.displayManager = {
    defaultSession = "niri";

    dux-greeter = {
      enable = true;
      compositor.name = "niri";
      # Copy the user's shell settings, session (wallpaper) and generated colours into
      # /var/lib/dms-greeter on every greetd start so the login screen matches the desktop.
      configHome = "/home/${user}";
    };
  };

  # Appended to the greeter's built-in niri config by dms-greeter (niriOverrideFiles).
  # Keep it to presentation only: cursor size for the HiDPI panel.
  environment.etc."greetd/niri_overrides.kdl".text = ''
    cursor {
        xcursor-theme "Adwaita"
        xcursor-size 24
    }
  '';
}
