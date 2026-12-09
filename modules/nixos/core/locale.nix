{ lib, pkgs, ... }:

{
  time.timeZone = "Asia/Ho_Chi_Minh";

  i18n = {
    # English messages, Vietnamese regional formats (dates, numbers, currency, paper size),
    # as chosen at installation. Vietnamese text is typed through Fcitx5 Lotus.
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = lib.genAttrs [
      "LC_ADDRESS"
      "LC_IDENTIFICATION"
      "LC_MEASUREMENT"
      "LC_MONETARY"
      "LC_NAME"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TELEPHONE"
      "LC_TIME"
    ] (_: "vi_VN"); # glibc only defines vi_VN with UTF-8 (SUPPORTED: vi_VN/UTF-8)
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
  };
}
