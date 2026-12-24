_:

# System default applications (/etc/xdg/mimeapps.list). Choices made later in Dux Files or
# an application's "set as default" go to ~/.config/mimeapps.list, which takes precedence;
# deleting that file returns to these defaults.
let
  browser = "brave-origin.desktop";
  files = "dev.duxlabs.files.desktop";
  images = "org.gnome.Loupe.desktop";
  documents = "org.gnome.Papers.desktop";
  text = "dev.duxlabs.edit.desktop"; # Dux Edit
  video = "mpv.desktop";
  audio = "org.gnome.Decibels.desktop";
  office = "onlyoffice-desktopeditors.desktop";
  fonts = "org.gnome.font-viewer.desktop";
  diskImages = "gnome-disk-image-mounter.desktop"; # GNOME Disks: opens the image as a drive

  forAll =
    app: types:
    builtins.listToAttrs (
      map (type: {
        name = type;
        value = app;
      }) types
    );
in
{
  xdg.mime = {
    enable = true;
    defaultApplications =
      forAll browser [
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
        "text/html"
        "application/xhtml+xml"
      ]
      // forAll files [
        "inode/directory"
        "x-scheme-handler/trash"
        # Archives open as browsable folders; Dux Files extracts and compresses natively.
        "application/zip"
        "application/x-tar"
        "application/gzip"
        "application/x-compressed-tar"
        "application/x-bzip2-compressed-tar"
        "application/x-xz-compressed-tar"
        "application/x-zstd-compressed-tar"
        "application/x-7z-compressed"
        "application/vnd.rar"
      ]
      // forAll images [
        "image/png"
        "image/jpeg"
        "image/gif"
        "image/webp"
        "image/avif"
        "image/heif"
        "image/jxl"
        "image/tiff"
        "image/bmp"
        "image/svg+xml"
      ]
      // forAll documents [
        "application/pdf"
        "image/vnd.djvu"
        "application/x-cbz"
        "application/vnd.comicbook+zip"
      ]
      # `xdg-open`, unlike Dux Files, knows only the exact type and hands every other one to
      # the browser, so the types are listed one by one.
      // forAll text [
        "text/plain"
        "text/markdown"
        "application/json"
        "application/sql"
        "application/x-shellscript"
        "application/x-perl"
        "application/x-php"
        "application/x-powershell"
        "application/x-bat"
        "application/x-subrip"
        "text/vtt"
        "text/x-ssa"
        "text/x-tex"
        "text/x-bibtex"
        "text/x-csharp"
        "text/x-kotlin"
        "text/x-haskell"
        "text/x-scala"
        "text/x-dockerfile"
        "text/x-objcsrc"
        "text/julia"
        "message/rfc822"
        # What the MIME database makes of .ts and .tsx: a Qt translation, a map of the Tiled
        # editor. Both count as XML, which opens in the browser.
        "text/vnd.trolltech.linguist"
        "application/x-tiled-tsx"
      ]
      // forAll "code.desktop" [ "application/x-ipynb+json" ] # notebooks: VS Code runs them
      // forAll "mail.desktop" [ "x-scheme-handler/mailto" ] # modules/home/apps/browsers.nix
      // forAll video [
        "video/mp4"
        "video/matroska"
        "video/x-matroska"
        "audio/matroska"
        "video/webm"
        "video/quicktime"
        "video/x-msvideo"
        "video/vnd.avi"
        "video/mp2t"
        "video/mpeg"
        "video/ogg"
      ]
      // forAll audio [
        "audio/mpeg"
        "audio/flac"
        "audio/ogg"
        "audio/opus"
        "audio/x-wav"
        "audio/vnd.wave"
        "audio/x-m4b"
        "audio/mp4"
        "audio/aac"
      ]
      // forAll office [
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        "application/msword"
        "application/vnd.ms-excel"
        "application/vnd.ms-powerpoint"
        "application/vnd.oasis.opendocument.text"
        "application/vnd.oasis.opendocument.spreadsheet"
        "application/vnd.oasis.opendocument.presentation"
        "application/rtf"
        "text/csv"
        "application/vnd.ms-word.document.macroenabled.12"
        "application/vnd.ms-excel.sheet.macroenabled.12"
        "application/vnd.ms-powerpoint.presentation.macroenabled.12"
      ]
      // forAll fonts [
        "font/ttf"
        "font/otf"
        "font/collection"
        "font/woff"
        "font/woff2"
      ]
      // forAll diskImages [
        "application/vnd.efi.iso"
        "application/vnd.efi.img"
        "application/x-cd-image"
        "application/x-iso9660-image"
        "application/x-raw-disk-image"
      ];
  };
}
