{
  config,
  lib,
  ...
}:

let
  mineralJade = import ../../assets/theme/mineral-jade.nix;

  paletteSpecs = {
    "mineral-jade" = mineralJade.palettes.MineralJade;
    "glacier" = mineralJade.palettes.Glacier;
    "aurum-slate" = mineralJade.palettes.AurumSlate;
  };

  mkGhosttyTheme =
    variant:
    let
      t = variant.terminal;
    in
    {
      palette = [
        "0=${t.normal.black}"
        "1=${t.normal.red}"
        "2=${t.normal.green}"
        "3=${t.normal.yellow}"
        "4=${t.normal.blue}"
        "5=${t.normal.magenta}"
        "6=${t.normal.cyan}"
        "7=${t.normal.white}"
        "8=${t.bright.black}"
        "9=${t.bright.red}"
        "10=${t.bright.green}"
        "11=${t.bright.yellow}"
        "12=${t.bright.blue}"
        "13=${t.bright.magenta}"
        "14=${t.bright.cyan}"
        "15=${t.bright.white}"
      ];
      inherit (t) background foreground;
      cursor-color = t.cursor;
      cursor-text = t.cursor_text;
      selection-background = t.selection_bg;
      selection-foreground = t.selection_fg;
      split-divider-color = variant.outline_variant;
      unfocused-split-fill = t.background;
    };

  generatedThemes = lib.concatMapAttrs (slug: palette: {
    "${slug}-dark" = mkGhosttyTheme palette.dark;
    "${slug}-light" = mkGhosttyTheme palette.light;
  }) paletteSpecs;

  selectedPalette = config.atelier.terminal.palette;
in
{
  options.atelier.terminal.palette = lib.mkOption {
    type = lib.types.enum [
      "mineral-jade"
      "glacier"
      "aurum-slate"
    ];
    default = "mineral-jade";
    description = ''
      Mineral Jade palette family used by Ghostty's adaptive light/dark theme selector.
    '';
  };

  config.programs.ghostty = {
    enable = true;
    enableBashIntegration = true;
    themes = generatedThemes;

    settings = {
      theme = lib.mkDefault "light:${selectedPalette}-light,dark:${selectedPalette}-dark";

      font-family = "JetBrainsMono Nerd Font Mono";
      font-size = 11;
      window-title-font-family = "Inter";

      window-padding-x = 14;
      window-padding-y = 10;
      window-padding-balance = true;
      window-padding-color = "background";

      # Desktop modules tune opacity/blur (NUN: 0.92 + blur via ext_background_effect_v1; GNOME: 0.96 without blur).
      background-opacity = lib.mkDefault 0.96;
      background-opacity-cells = false;
      background-blur = lib.mkDefault false;
      unfocused-split-opacity = 0.94;
      minimum-contrast = 1.1;

      cursor-style = "block";
      cursor-style-blink = false;

      scrollback-limit-bytes = 33554432;

      window-decoration = "auto";
      window-theme = "auto";

      mouse-hide-while-typing = true;
      confirm-close-surface = true;

      shell-integration = "detect";
      shell-integration-features = "no-cursor";

      # Preserve Ghostty defaults and add GNOME-safe split navigation (GNOME Mutter grabs Ctrl+Alt+Arrow).
      keybind = [
        "ctrl+alt+h=goto_split:left"
        "ctrl+alt+j=goto_split:down"
        "ctrl+alt+k=goto_split:up"
        "ctrl+alt+l=goto_split:right"
      ];
    };
  };
}
