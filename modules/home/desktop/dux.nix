{
  config,
  lib,
  pkgs,
  ...
}:

# Dux Shell keeps its preferences in ~/.config/dms/settings.json and rewrites that file
# from Settings, so it is seeded once (version-less, which Dux treats as current-format)
# rather than linked read-only. Only workstation-specific deviations from Dux defaults
# are listed; everything else follows upstream defaults. Policy (fonts, idle, power) is
# written out below; the owner's interface choices made in Settings (bar layout, clock,
# lock screen, launcher, notepad, weather, cursor, touchpad) are kept as Dux wrote them in
# dux-preferences.json, so a fresh install starts where this one is.
#
# Because the seed carries no version, Dux runs none of its settings migrations on it: when
# a release changes the format (SettingsStore.migrateToVersion), the seed and the managed
# keys must be brought to the new format here. 2.2 (format 52) replaced the bar's CPU,
# memory and network widgets with system-monitor widgets, turned the animation durations
# into one speed step, and shows a dock unless one is configured. The owner's existing
# settings file is migrated by Dux itself on first start.
#
# The look (Mineral Jade) is the exception: its keys are `managed`, merged back on every
# activation, so the theme stays declarative while everything else remains the user's.
# Dux passes the theme's exact colours to its templates, which then theme GTK (dank-colors
# .css), Qt (DankMatugen.colors via qt5ct/qt6ct), Fcitx5, niri's focus ring and Firefox.
# Ghostty and VS Code get hand-written themes instead (terminal.nix, vscode.nix): Dux would
# derive their ANSI colours algorithmically rather than use the designed palette.
let
  palette = import ../../theme/mineral-jade.nix;
  themeFile = "${config.xdg.configHome}/dms/themes/mineral-jade.json";

  # Dux theme roles (Material 3 names) from the palette.
  roles = c: {
    primary = c.jade;
    primaryText = c.onAccent;
    primaryContainer = c.jadeContainer;
    onPrimaryContainer = c.onJadeContainer;
    secondary = c.sage;
    secondaryText = c.onAccent;
    secondaryContainer = c.hover;
    onSecondaryContainer = c.text;
    tertiary = c.champagne;
    tertiaryText = c.onAccent;
    tertiaryContainer = c.champagneContainer;
    onTertiaryContainer = c.onChampagneContainer;
    inherit (c)
      error
      errorContainer
      info
      background
      shadow
      ;
    errorText = c.onAccent;
    errorContainerText = c.onErrorContainer;
    warning = c.champagne;
    success = c.jade;

    backgroundText = c.text;
    surface = c.background;
    surfaceText = c.text;
    surfaceVariant = c.hover;
    surfaceVariantText = c.textSecondary;
    surfaceTint = c.jade;
    surfaceContainerLowest = c.lowest;
    surfaceContainerLow = c.backgroundAlt;
    surfaceContainer = c.container;
    surfaceContainerHigh = c.elevated;
    surfaceContainerHighest = c.elevatedHigh;
    surfaceBright = c.hover;
    surfaceDim = c.lowest;
    outline = c.outlineStrong;
    outlineVariant = c.outline;
    scrim = c.shadow;
  };

  theme = {
    id = "mineral-jade";
    name = "Mineral Jade";
    version = "1.0.0";
    author = "nix-config";
    description = "Dark graphite, desaturated jade, porcelain, silver sage and champagne.";
    dark = roles palette.dark // {
      inverseSurface = palette.light.background;
      inverseOnSurface = palette.light.text;
      inversePrimary = palette.light.jade;
    };
    light = roles palette.light // {
      inverseSurface = palette.dark.elevated;
      inverseOnSurface = palette.dark.text;
      inversePrimary = palette.dark.jade;
    };
  };

  settings = {
    # Typography shared with GTK/Qt apps (system fontconfig defaults).
    fontFamily = palette.fonts.sans;
    monoFontFamily = palette.fonts.mono;
    clockFormat = "24h";

    # Idle policy in seconds (values from Dux's allowed list). Dux starts its timers again when
    # it locks, so the suspend comes that long after the lock, not after the last input. Plugged
    # in: lock after 10 min, screen off 15 s later, suspend 20 min after the lock. On battery:
    # lock and screen off after 5 min, suspend 15 min after the lock. Video playback and meetings
    # inhibit idle (ScreenSaver API), and so does Keep Awake.
    acLockTimeout = 600;
    acMonitorTimeout = 900; # counts only while the session is not locked
    acPostLockMonitorTimeout = 15;
    acSuspendTimeout = 1200;
    batteryMonitorTimeout = 300;
    batteryLockTimeout = 300;
    batterySuspendTimeout = 900;
    lockBeforeSuspend = true;
    loginctlLockIntegration = true;

    # Fingerprint unlock on the lock screen (password always works as well).
    enableFprint = true;

    # Power menu: "Restart to Windows" (one-time EFI BootNext to Windows Boot Manager).
    powerMenuBootEntries = [
      {
        id = "0001";
        label = "Windows Boot Manager";
      }
    ];
  };

  look = {
    currentThemeName = "custom";
    currentThemeCategory = "custom";
    customThemeFile = themeFile;
    fontFamily = palette.fonts.sans;
    monoFontFamily = palette.fonts.mono;

    # Translucency over niri's background blur (Dux surfaces request it themselves).
    # Bar and pop-outs at 76%; Dux's own windows and cards a little denser for reading.
    blurEnabled = true;
    blurStrength = 0; # leave the blur radius to niri's `blur {}` (niri.kdl)
    popupTransparency = palette.opacity.shell;
    floatingWindowTransparency = palette.opacity.shellWindows;
    floatingWindowForegroundTransparency = palette.opacity.shellCards;
    foregroundLayerTransparency = palette.opacity.shellCards;

    # Geometry: 12 px window corners, 8 px gaps, 2 px focus ring (written to dms/layout.kdl).
    niriLayoutRadiusOverride = 12;
    niriLayoutGapsOverride = 8;
    niriLayoutBorderSize = 2;

    # Soft shadows tinted with the palette's shadow tone instead of pure black.
    m3ElevationColorMode = "custom";
    m3ElevationCustomColor = palette.dark.shadow;
    m3ElevationIntensity = 10;
    m3ElevationOpacity = 26;

    # Motion: short and exact, no overshoot. Dux 2.2 scales its own timings by one step
    # instead of taking durations; "Shorter" (0, half the stock timings) gives 75/150/250 ms
    # for short/medium/long changes, the 72/144/240 ms that 2.1's 240 ms base gave this look.
    # Spring 0 is "Smooth", a critically damped spring.
    motionDuration = 0;
    springBounce = 0;

    # These two apps carry the designed palette themselves.
    matugenTemplateGhostty = false;
    matugenTemplateVscode = false;

    # Icons: Dux Icons, which Dux 2.2 builds from the theme's colours in-process (jade
    # tiles) under ~/.local/share/icons and then sets for GTK and Qt. The pack inherits
    # Adwaita, then hicolor, for icons it does not draw (menu and toolbar actions, other
    # apps). One pack for both modes: Dux reads iconThemeDark unless iconThemePerMode is set.
    iconThemeDark = "dux-icons";
    iconThemeLight = "dux-icons";
  };

  # Not taste, but what keeps the session alive. While it is locked with the displays off,
  # niri 26.04 frees no buffers, and with "render control" Dux 2.2 draws a new one every
  # second: here 33 GB in half an hour, until the kernel killed the shell (dux-shell #4705).
  # The next release of niri frees them (a5920c9c), and Dux gets its default back.
  repairs = {
    renderControlEnabled = lib.versionAtLeast (lib.getVersion pkgs.niri) "26.05"; # no 26.04.x
  };
in
{
  xdg.configFile = {
    "dms/themes/mineral-jade.json".text = builtins.toJSON theme;

    # GTK 3/4 apps use the colours Dux renders from the theme (dank-colors.css, rewritten on
    # every theme or light/dark change). Dux recognises these files as user-managed imports.
    "gtk-3.0/gtk.css".text = ''
      @import url("dank-colors.css");
    '';
    "gtk-4.0/gtk.css".text = ''
      @import url("dank-colors.css");
    '';
  };

  workstation.seed = {
    ".config/dms/settings.json" = {
      source = pkgs.writeText "dms-settings.json" (
        builtins.toJSON (settings // lib.importJSON ./dux-preferences.json // look // repairs)
      );
      managed = look // repairs;
    };

    # Installed plugins are off until this file names them. Seeded, so that switching one off
    # in Settings > Plugins lasts; the capture key works without its toolbar, too.
    ".config/dms/plugin_settings.json".source = pkgs.writeText "dms-plugin-settings.json" (
      builtins.toJSON { captureToolbar.enabled = true; }
    );

    # Qt apps (QT_QPA_PLATFORMTHEME=qt5ct): Dux's colour scheme and the system fonts. Seeded,
    # because Dux and the qt5ct/qt6ct tools edit these files in place.
    ".config/qt5ct/qt5ct.conf".source = pkgs.writeText "qt5ct.conf" ''
      [Appearance]
      color_scheme_path=${config.home.homeDirectory}/.local/share/color-schemes/DankMatugen.colors
      custom_palette=true
      icon_theme=Adwaita
      standard_dialogs=xdgdesktopportal
      style=Fusion

      [Fonts]
      fixed="${palette.fonts.mono},11,-1,5,50,0,0,0,0,0"
      general="${palette.fonts.sans},11,-1,5,50,0,0,0,0,0"
    '';
    ".config/qt6ct/qt6ct.conf".source = pkgs.writeText "qt6ct.conf" ''
      [Appearance]
      color_scheme_path=${config.home.homeDirectory}/.local/share/color-schemes/DankMatugen.colors
      custom_palette=true
      icon_theme=Adwaita
      standard_dialogs=xdgdesktopportal
      style=Fusion

      [Fonts]
      fixed="${palette.fonts.mono},11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
      general="${palette.fonts.sans},11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    '';
  };
}
