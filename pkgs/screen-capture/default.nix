{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  coreutils,
  gnused,
  imagemagick,
  jq,
  tesseract,
  tileIcon,
  zbar,
}:

# `dms`, `niri` and `systemctl` are deliberately taken from the session PATH, as in
# display-mode. The toolbar itself is a Dux Shell plugin (passthru.toolbar), installed by
# modules/nixos/desktop/dux.nix.
let
  corners = ''<path d="M3 8V5a2 2 0 0 1 2-2h3M16 3h3a2 2 0 0 1 2 2v3M21 16v3a2 2 0 0 1-2 2h-3M8 21H5a2 2 0 0 1-2-2v-3"/>'';

  script = writeShellApplication {
    name = "screen-capture";
    runtimeInputs = [
      coreutils
      gnused
      imagemagick
      jq
      # The languages typed here, out of 130 (1 GB).
      (tesseract.override {
        enableLanguages = [
          "eng"
          "vie"
          "deu"
        ];
      })
      zbar
    ];
    text = builtins.readFile ./screen-capture.sh;
  };

  entry =
    command: name: icon: comment:
    makeDesktopItem {
      name = "screen-capture-${command}";
      desktopName = name;
      genericName = "Screenshot";
      inherit comment icon;
      exec = "screen-capture ${command}";
      categories = [
        "Utility"
        "Graphics"
      ];
      keywords = [
        "screenshot"
        "snip"
        "capture"
        "screen"
        "record"
        "ocr"
        "text"
        "qr"
      ];
    };
in
symlinkJoin {
  name = "screen-capture";
  paths = [
    script
    (entry "open" "Capture" "screen-capture"
      "Screenshot, text recognition, colour picker or recording (Super+Shift+S)"
    )
    (entry "text" "Copy Text from Screen" "screen-text" "Recognise the text or QR code in an area")
    (tileIcon {
      name = "screen-capture";
      drawing = ''${corners}<circle cx="12" cy="12" r="3"/>'';
    })
    (tileIcon {
      name = "screen-text";
      drawing = ''${corners}<path d="M8 9h8M8 12h8M8 15h5"/>'';
    })
  ];
  passthru.toolbar = ./toolbar;
  meta = {
    description = "Screenshots, text recognition and recording from one key, for niri and Dux Shell";
    mainProgram = "screen-capture";
    platforms = lib.platforms.linux;
  };
}
