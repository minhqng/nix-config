{ pkgs, ... }:

# Input methods: German (US) and Vietnamese (Fcitx5 Lotus), speaking the Wayland
# input-method-v2 protocol directly to niri. Ctrl+Space toggles between them.
#
# "German (US)" is fcitx5's keyboard-de-us entry pinned to the plain US layout (its item
# Layout equals the group layout, so fcitx5 never swaps the keymap): every key types as on
# US, and the umlauts addon (pkgs/fcitx5-umlauts) adds Left Alt+a/o/u/s -> ä/ö/ü/ß (with
# Shift or Caps Lock: Ä/Ö/Ü/ẞ). Right Alt and all other Alt shortcuts are untouched, and
# the addon does nothing while Lotus is active.
#
# The list below is the single definition: Home Manager keeps ~/.config/fcitx5/profile
# (which fcitx5 prefers over this system default) in step with it
# (modules/home/desktop/input-method.nix). Native Wayland clients reach it through text-input-v3 (GTK3/4, Qt >= 6.8.2,
# Chromium/Electron); X11 clients through XIM (XMODIFIERS) on xwayland-satellite.
#
# Lotus' uinput helper server (lotus-server, `hardware.uinput`) is deliberately absent:
# it exists for GNOME/Mutter, which lacks zwp_virtual_keyboard_v1; on niri Lotus uses that
# protocol instead (PreferVirtualKeyboard, upstream default).
#
# fcitx5 is started once per session by its XDG autostart entry, which niri.service pulls
# in through xdg-desktop-autostart.target.
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      # Do not export GTK_IM_MODULE / QT_IM_MODULE=fcitx globally (fcitx upstream advice on
      # Wayland compositors with text-input-v3): GTK picks text-input-v3 on its own.
      waylandFrontend = true;
      addons = [
        pkgs.fcitx5-lotus
        pkgs.fcitx5-lua
        pkgs.workstation.fcitx5-umlauts
      ];

      # System default profile (/etc/xdg/fcitx5/profile). The first item is the "inactive"
      # input method; DefaultIM is the one Ctrl+Space activates.
      settings.inputMethod = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "lotus";
        };
        "Groups/0/Items/0" = {
          Name = "keyboard-de-us";
          Layout = "us";
        };
        "Groups/0/Items/1" = {
          Name = "lotus";
          Layout = "";
        };
      };
    };
  };

  environment.sessionVariables = {
    # Qt >= 6.8.2 tries these in order: native text-input-v3 first, then the fcitx and
    # ibus plugins (fcitx5 implements the IBus protocol for apps bundling Qt's ibus plugin).
    QT_IM_MODULES = "wayland;fcitx;ibus";
    # Older Qt 5/6 builds only read the singular variable.
    QT_IM_MODULE = "fcitx";
  };
}
