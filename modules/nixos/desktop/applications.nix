{ lib, pkgs, ... }:

# Applications whose NixOS modules integrate with system state (policies, portals inside
# FHS environments, system font set). Per-user applications live in Home Manager.
{
  programs = {
    firefox = {
      enable = true;
      preferences = {
        # Native open/save dialogs through the portal, i.e. Dux Files.
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        "widget.use-xdg-desktop-portal.mime-handler" = 1;
        # VA-API decoding on Iris Xe (iHD driver).
        "media.ffmpeg.vaapi.enabled" = true;
      };
    };

    # Zoom runs in an FHS environment; the module adds xdg-desktop-portal and the session's
    # portal backends to it so screen sharing goes through PipeWire (niri ScreenCast).
    zoom-us.enable = true;

    # ONLYOFFICE only sees fonts it can copy into its FHS environment as regular files;
    # the module passes the system font set (fonts.packages). User-imported fonts in
    # ~/.local/share/fonts are read directly.
    onlyoffice.enable = true;

    # Files to and from a phone or another computer on the same network, with an app on the
    # other side (iPhone, Android, Windows). Listens only while it is open; the module lets
    # its port (53317) through the firewall.
    localsend.enable = true;
  };

  environment = {
    # mpv decodes on the CPU unless told otherwise: eight times the work for a 4K film.
    # ~/.config/mpv/mpv.conf still wins.
    etc."mpv/mpv.conf".text = "hwdec=auto\n";

    systemPackages = with pkgs; [
      # GNOME-class everyday utilities that Dux does not replace.
      loupe # image viewer
      papers # document viewer (PDF, DjVu, comics)
      gnome-calculator
      gnome-clocks # alarms, timers, stopwatch, world clocks
      gnome-sound-recorder
      baobab # disk usage analyzer
      gnome-disk-utility # partitions, SMART, disk images
      gnome-font-viewer
      snapshot # camera
      decibels # audio player
      # Video player. mpv has no MPRIS of its own; the script registers it on the session bus,
      # so the media keys (Dux's `mpris` IPC) and Dux's media panel control it.
      (mpv.override { scripts = [ mpvScripts.mpris ]; })
      pavucontrol # per-application audio routing
      seahorse # passwords and keys (GNOME Keyring)
      switcheroo # converts pictures, e.g. a phone's HEIC to JPEG
      ffmpeg-headless
      pdfarranger # joins, splits and reorders PDF pages, which Papers does not
      xdg-utils
      libnotify
      workstation.display-mode
      workstation.import-windows-fonts
      workstation.emoji-picker # Super+.
      workstation.screen-capture # Super+Shift+S, Print
      workstation.screen-record # Super+Alt+V
      workstation.showcase # Super+Alt+F

      # Command-line PDF tools and fast content and name search. Dux Files does not call
      # them; its wrapper carries its own poppler-utils.
      poppler-utils
      ripgrep
      fd

      # Spelling dictionaries for Dux Edit (the text editor, dux.nix), which looks for them in
      # /run/current-system/sw/share/hunspell; other enchant/hunspell users read them too.
      # British English and German as typed here; nixpkgs has no Vietnamese dictionary.
      hunspellDicts.en_GB-ise
      hunspellDicts.de_DE

      # Thumbnails of HEIC, AVIF, JPEG XL and other pictures Dux Files does not decode itself.
      glycin-thumbnailer
    ];

    # Freedesktop thumbnailers shipped by the apps above (Papers for documents, Font Viewer
    # for fonts, Glycin for pictures) for Dux Files; it runs them sandboxed with bubblewrap.
    pathsToLink = [ "/share/thumbnailers" ];

    # Launcher entries that only get in the way: a printer page and test tools that nobody opens
    # from there, and settings that Dux owns. The programs stay. First of all, so that the MIME
    # cache is built without them.
    extraSetup = lib.mkBefore ''
      rm -f $out/share/applications/{cups,nixos-manual,qv4l2,qvidcap,qt5ct,qt6ct,fcitx5-configtool}.desktop
    '';
  };
}
