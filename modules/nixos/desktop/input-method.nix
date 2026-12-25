{ pkgs, ... }:

# Input methods: German (US) and Vietnamese (Fcitx5 Lotus), speaking the Wayland
# input-method-v2 protocol directly to niri. Ctrl+Space toggles between them.
#
# "German (US)" is xkeyboard-config's de(us): the US layout, key for key, with Right Alt as
# the third-level key: AltGr+a/o/u/s -> ä/ö/ü/ß (with Shift: Ä/Ö/Ü/ẞ), AltGr+e -> €,
# AltGr+3 -> § (Shift: °), AltGr+-/;/'/[ -> ß/ö/ä/ü and AltGr+c -> Compose (any other
# character: „ “ – … through compose sequences). niri keeps the plain US keymap; fcitx5
# types with de(us) only while German is the active input method (its item has no layout
# of its own, so fcitx5 keeps a de(us) key state for it), so Right Alt is an ordinary Alt
# under Lotus and in compositor shortcuts. Left Alt is never affected.
#
# The list below is the single definition: Home Manager keeps ~/.config/fcitx5/profile
# (which fcitx5 prefers over this system default) in step with it
# (modules/home/desktop/input-method.nix). Native Wayland clients reach it through
# text-input-v3 (GTK3/4, Qt >= 6.8.2, Chromium/Electron); X11 clients through XIM
# (XMODIFIERS) on xwayland-satellite.
#
# Lotus' uinput helper server (lotus-server, `hardware.uinput`) is deliberately absent:
# it exists for GNOME/Mutter, which lacks zwp_virtual_keyboard_v1; on niri Lotus uses that
# protocol instead (PreferVirtualKeyboard, upstream default).
#
# fcitx5 is started once per session by its XDG autostart entry, which niri.service pulls
# in through xdg-desktop-autostart.target.
#
# Settings: Dux Settings > Input method (Dux 2.2) changes fcitx5's options and addons over
# fcitx5's D-Bus controller, as the separate configuration tool does, so the tool
# (fcitx5-configtool) is left out of fcitx5's package below. Dux shows most options; the
# few it cannot draw it names on the addon's page, and those are set here
# (settings.globalOptions, settings.addons). The fcitx5 tray menu's "Configure" entry,
# which starts the tool, does nothing. Lotus keeps its own settings window. The
# input-method list itself is declared here (see below).
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      # Do not export GTK_IM_MODULE / QT_IM_MODULE=fcitx globally (fcitx upstream advice on
      # Wayland compositors with text-input-v3): GTK picks text-input-v3 on its own.
      waylandFrontend = true;
      addons = [ pkgs.fcitx5-lotus ];

      # Dux Shell owns clipboard history (Super+V). fcitx5's clipboard addon would keep a
      # second one and take Ctrl+; from GTK's emoji chooser. `[Behavior/DisabledAddons]`
      # is fcitx5's list layout (fcitx-config marshallfunction.h); /etc/xdg/fcitx5/config.
      settings.globalOptions."Behavior/DisabledAddons"."0" = "clipboard";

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
          Layout = "";
        };
        "Groups/0/Items/1" = {
          Name = "lotus";
          Layout = "";
        };
      };
    };
  };

  # The nixpkgs fcitx5 module builds its package from qt6Packages.fcitx5-with-addons and
  # also refers to it in QT_PLUGIN_PATH, so the tool is removed from that package itself.
  nixpkgs.overlays = [
    (_: prev: {
      qt6Packages = prev.qt6Packages.overrideScope (
        _: qprev: {
          fcitx5-with-addons = qprev.fcitx5-with-addons.override { withConfigtool = false; };
        }
      );
    })
  ];

  environment.sessionVariables = {
    # Qt >= 6.8.2 tries these in order: native text-input-v3 first, then the fcitx and
    # ibus plugins (fcitx5 implements the IBus protocol for apps bundling Qt's ibus plugin).
    QT_IM_MODULES = "wayland;fcitx;ibus";
    # Older Qt 5/6 builds only read the singular variable.
    QT_IM_MODULE = "fcitx";
  };
}
