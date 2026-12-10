{ lib, pkgs, ... }:

{
  time.timeZone = "Asia/Ho_Chi_Minh";

  i18n = {
    # English throughout: messages and every regional format. en_GB only supplies the
    # conventions a US default would get wrong here: 24-hour time, day-month dates and a
    # Monday-first week (LC_TIME), metric units (LC_MEASUREMENT) and A4 paper (LC_PAPER).
    # Vietnamese is typed through Fcitx5 Lotus, never selected as a system language.
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = lib.genAttrs [
      "LC_TIME"
      "LC_MEASUREMENT"
      "LC_PAPER"
    ] (_: "en_GB.UTF-8");
  };

  # Keymap source for the console, X11 compatibility layers and niri (via org.freedesktop.locale1
  # when neither config.kdl nor Dux's input.kdl sets an explicit xkb layout).
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  console = {
    useXkbConfig = true;
    # Legible recovery console on the 3072x1920 panel, loaded in stage 1.
    earlySetup = true;
    font = "${pkgs.terminus_font}/share/consolefonts/ter-v32n.psf.gz";
    packages = [ pkgs.terminus_font ];
    # The terminal palette of the desktop (Mineral Jade) on the virtual consoles too.
    colors = map (lib.removePrefix "#") (import ../../theme/mineral-jade.nix).ansi.dark;
  };
}
