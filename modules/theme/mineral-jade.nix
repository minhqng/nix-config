# Mineral Jade — Hardware Edition: the workstation's single colour source.
#
# Dark graphite, desaturated jade, porcelain, silver sage and champagne, matched to the
# Dark Green Inspiron 16 Plus. Dark is the primary identity; light keeps the same language.
# Distribution: ~80% neutral surfaces, ~15% text and secondary elements, ~5% accents. Jade is
# the interaction colour, champagne a rare highlight; blue, cyan, amethyst and red carry
# meaning (information, tools, special, error) rather than decoration.
#
# Plain data (no module): imported by the Dux theme, terminal, prompt, fastfetch, VS Code,
# console and the contrast check in tests/theme.nix. Values are "#RRGGBB".
{
  dark = {
    lowest = "#0E1618"; # wells and the deepest layer
    background = "#121B1E"; # main surface
    backgroundAlt = "#182326"; # secondary surface
    container = "#1C282B";
    elevated = "#202D31"; # raised surfaces, cards
    elevatedHigh = "#273639";
    hover = "#2D4043"; # hover and selection
    outline = "#35484B"; # hairlines
    outlineStrong = "#859994"; # field borders and dividers that must read
    shadow = "#070B0C";
    text = "#E4ECE9";
    textSecondary = "#A8B8B4";
    textMuted = "#859994";
    jade = "#98C8BC"; # primary accent
    jadeContainer = "#274940";
    onJadeContainer = "#C9E6DE";
    sage = "#A9BDB8"; # secondary accent
    champagne = "#D8BD86"; # tertiary accent
    champagneContainer = "#453921";
    onChampagneContainer = "#F1E2C2";
    error = "#E6A1A1";
    errorContainer = "#5A2A2C";
    onErrorContainer = "#F6D5D5";
    info = "#95B8D1";
    amethyst = "#C2A8CB";
    celadon = "#82C6C0";
    onAccent = "#0E1618"; # text on jade and other light accents
  };

  light = {
    lowest = "#F4F8F6";
    background = "#EEF3F1"; # porcelain
    backgroundAlt = "#E5ECE9";
    container = "#E2EAE7";
    elevated = "#DCE5E2";
    elevatedHigh = "#D3DEDA";
    hover = "#CBD8D4";
    outline = "#A3B5B0";
    outlineStrong = "#6F827D";
    shadow = "#1A2A27";
    text = "#14201E";
    textSecondary = "#40524E";
    textMuted = "#5B6E69";
    jade = "#1E5C4E";
    jadeContainer = "#C5E3DA";
    onJadeContainer = "#0B2C24";
    sage = "#435D57";
    champagne = "#785819";
    champagneContainer = "#F0E0BC";
    onChampagneContainer = "#2E1F00";
    error = "#A94446";
    errorContainer = "#F7DADA";
    onErrorContainer = "#410E10";
    info = "#2F5F82";
    amethyst = "#6E4C7A";
    celadon = "#1F6B66";
    onAccent = "#F4F8F6";
  };

  # ANSI 0-15 (black red green yellow blue magenta cyan white, then bright).
  ansi = {
    dark = [
      "#202D31"
      "#E6A1A1"
      "#98C8BC"
      "#D8BD86"
      "#95B8D1"
      "#C2A8CB"
      "#82C6C0"
      "#C7D5D1"
      "#859994"
      "#EEB4B4"
      "#A5D7C9"
      "#E3CC9B"
      "#AAC7DC"
      "#D1BBD9"
      "#97D4CE"
      "#E4ECE9"
    ];
    # Derived for porcelain: every colour used as text keeps WCAG AA (4.5:1) on #EEF3F1.
    light = [
      "#2A3936"
      "#A94446"
      "#1E5C4E"
      "#785819"
      "#2F5F82"
      "#6E4C7A"
      "#1F6B66"
      "#BCC9C5"
      "#5B6E69"
      "#963234"
      "#16493E"
      "#634810"
      "#244E6D"
      "#5C3D67"
      "#175753"
      "#14201E"
    ];
  };

  # Opacity of translucent surfaces (with compositor blur behind them). Text-heavy
  # surfaces are a little denser than chrome so reading never competes with the wallpaper:
  # a card (0.84) on a panel (0.76) covers 96% of what is behind it.
  opacity = {
    shell = 0.76; # Dux bar, launcher, control centre, notifications, OSDs
    shellWindows = 0.8; # Dux's own windows (Settings, Notepad)
    shellCards = 0.84; # cards and fields inside translucent shell surfaces
    terminal = 0.8; # Ghostty
  };

  # Motion: short and exact, no overshoot.
  motion = {
    popoutMs = 180;
    modalMs = 220;
    notificationMs = 200;
    baseMs = 240; # large surface changes; Dux derives shorter steps from it
  };

  fonts = {
    sans = "Inter";
    mono = "JetBrainsMono Nerd Font Mono";
  };
}
