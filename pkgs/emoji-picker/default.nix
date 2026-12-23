{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  runCommand,
  python3,
  cldr-annotations,
  unicode-emoji,
  coreutils,
  jq,
  tileIcon,
}:

# `dms` and `niri` are deliberately taken from the session PATH, as in display-mode. The list
# is made at build time; CLDR (120 MB) stays out of the system.
let
  list = runCommand "emoji-list" { nativeBuildInputs = [ python3 ]; } ''
    python3 ${./generate.py} "$(find ${unicode-emoji}/ -name emoji-test.txt)" \
      ${cldr-annotations}/share/unicode/cldr/common >$out
    [ "$(wc -l <$out)" -gt 2000 ]
  '';

  script = writeShellApplication {
    name = "emoji-picker";
    runtimeInputs = [
      coreutils
      jq
    ];
    runtimeEnv.EMOJI_LIST = list;
    text = builtins.readFile ./emoji-picker.sh;
  };

  entry = makeDesktopItem {
    name = "emoji-picker";
    desktopName = "Emoji and Symbols";
    genericName = "Emoji picker";
    comment = "Find an emoji or a symbol by name and insert it (Super+.)";
    exec = "emoji-picker";
    icon = "emoji-picker";
    categories = [ "Utility" ];
    keywords = [
      "emoji"
      "smiley"
      "symbol"
      "character"
      "unicode"
    ];
  };
in
symlinkJoin {
  name = "emoji-picker";
  paths = [
    script
    entry
    (tileIcon {
      name = "emoji-picker";
      drawing = ''<circle cx="12" cy="12" r="9"/><path d="M8 14.5a4.5 4.5 0 0 0 8 0M9 9.5v.01M15 9.5v.01"/>'';
    })
  ];
  passthru = { inherit list; };
  meta = {
    description = "Emoji and symbol picker for niri and Dux Shell, searched in English or Vietnamese";
    mainProgram = "emoji-picker";
    platforms = lib.platforms.linux;
  };
}
