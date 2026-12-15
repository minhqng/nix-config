{ pkgs, ... }:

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
  };

  environment.systemPackages = with pkgs; [
    # GNOME-class everyday utilities that Dux does not replace.
    loupe # image viewer
    papers # document viewer (PDF, DjVu, comics)
    gnome-text-editor
    gnome-calculator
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
    xdg-utils
    libnotify
    workstation.display-mode
    workstation.import-windows-fonts
    workstation.screen-record # Super+Alt+V

    # Dux Files looks up ripgrep and fd on PATH for content and name search. Its wrapper
    # already carries poppler-utils (PDF previews); this copy is for the command line.
    poppler-utils
    ripgrep
    fd
  ];

  # Freedesktop thumbnailers shipped by the apps above (Papers for documents, Font Viewer
  # for fonts) for Dux Files; it runs them sandboxed with bubblewrap.
  environment.pathsToLink = [ "/share/thumbnailers" ];
}
