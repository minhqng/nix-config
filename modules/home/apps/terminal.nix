{ config, lib, ... }:

# Ghostty: Mineral Jade (dark primary, porcelain light), translucent over niri's blur, a
# bar cursor with a short trail (ghostty/cursor-trail.glsl), JetBrainsMono Nerd Font Mono.
let
  palette = import ../../theme/mineral-jade.nix;

  theme = mode: c: {
    inherit (c) background;
    foreground = c.text;
    cursor-color = c.jade;
    cursor-text = c.onAccent;
    selection-background = c.hover;
    selection-foreground = c.text;
    split-divider-color = c.outline;
    palette = lib.imap0 (i: colour: "${toString i}=${colour}") palette.ansi.${mode};
  };
in
{
  programs.ghostty = {
    enable = true;

    themes = {
      mineral-jade-dark = theme "dark" palette.dark;
      mineral-jade-light = theme "light" palette.light;
    };

    settings = {
      # Follows the desktop's light/dark preference (Dux Shell sets it).
      theme = "light:mineral-jade-light,dark:mineral-jade-dark";

      font-family = palette.fonts.mono;
      font-size = 11;

      # Translucent glass: niri blurs what shows through (window rule in niri.kdl).
      # Cells with an explicit background colour (TUIs, selections) stay opaque.
      background-opacity = palette.opacity.terminal;
      background-blur = false;

      window-decoration = "server";
      window-padding-x = 14;
      window-padding-y = 10;
      # Spread leftover pixels (the grid rarely divides the window exactly) evenly.
      window-padding-balance = true;
      window-padding-color = "background";
      unfocused-split-opacity = 0.9;

      # A thin bar cursor everywhere: by default, and at the shell prompt (the shell
      # integration "cursor" feature also asks for a bar). Full-screen programs may still
      # switch it (e.g. Vim's block in normal mode).
      cursor-style = "bar";
      cursor-style-blink = true;
      adjust-cursor-thickness = 1; # one pixel more than the font's stroke

      # Cursor trail. Ghostty draws it for 0.2 s after every move of the cursor
      # (pkgs/ghostty; as released, for as long as the window has the focus), and niri with it.
      # Whoever types moves it all the time, which takes a third of the GPU, so it is off on
      # battery: terminal-power (modules/home/desktop/session.nix) writes the file below.
      custom-shader = "${./ghostty/cursor-trail.glsl}";
      custom-shader-animation = true;
      config-file = "?${config.xdg.configHome}/ghostty/power.conf";

      gtk-single-instance = true;
      shell-integration-features = "cursor,sudo,title,ssh-env";
      mouse-hide-while-typing = true;
      copy-on-select = "none";
      scrollback-limit-bytes = 100000000;
      app-notifications = "no-clipboard-copy";
      # A long command that ends in a window without the focus says so (a rebuild, a download).
      notify-on-command-finish = "unfocused";
      notify-on-command-finish-action = "no-bell,notify";
      notify-on-command-finish-after = "30s";
    };
  };
}
