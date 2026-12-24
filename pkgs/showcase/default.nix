{
  lib,
  symlinkJoin,
  makeWrapper,
  makeDesktopItem,
  runCommand,
  writeText,
  asciiquarium-transparent,
  bash,
  bat,
  cava,
  cbonsai,
  coreutils,
  desktop-mode,
  fastfetch,
  pipes-rs,
  pythonProgram,
  rmatrix,
  tileIcon,
  util-linux,
}:

# `ghostty`, `niri`, `dms` and `dgop` are deliberately taken from the session PATH, as in
# display-mode: they must match what is running.
let
  palette = import ../../modules/theme/mineral-jade.nix;

  program = pythonProgram {
    name = "showcase";
    src = ./showcase.py;
    description = "Terminals of every shape, arranged on the wallpaper";
  };

  # A window a hand high would get four fish. This one is full of life from the start, and its
  # castle stands where the bowl does not cut it off.
  aquarium = asciiquarium-transparent.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./aquarium.patch ];
  });

  # The spectrum as numbers, for the sea: both channels, low notes in the middle.
  cavaSettings = lib.generators.toINI { } {
    general = {
      framerate = 30;
      bars = 48;
    };
    # Listens to what is playing, without keeping the sound card awake or looking like a
    # recording to the desktop.
    input = {
      active = 0;
      virtual = 1;
    };
    smoothing.monstercat = 1; # hills instead of single spikes
    output = {
      method = "raw";
      raw_target = "/dev/stdout";
      data_format = "ascii";
      ascii_max_range = 100;
      channels = "stereo";
    };
  };

  share = runCommand "showcase-share" { } ''
    mkdir $out
    cp ${writeText "palette.json" (builtins.toJSON { inherit (palette) dark light; })} $out/palette.json
    cp ${writeText "cava.conf" cavaSettings} $out/cava.conf
    cp ${../../modules/theme/mineral-jade.nix} $out/mineral-jade.nix
  '';
in
symlinkJoin {
  name = "showcase";
  paths = [
    (makeDesktopItem {
      name = "io.github.minhqng.showcase"; # the windows' app id
      desktopName = "Showcase";
      genericName = "Terminals on the wallpaper";
      comment = "Terminals of every shape, arranged on the wallpaper (Super+Alt+F)";
      exec = "showcase";
      icon = "showcase";
      categories = [ "Utility" ];
      keywords = [
        "fastfetch"
        "cmatrix"
        "rice"
        "unixporn"
        "screensaver"
      ];
    })
    (tileIcon {
      name = "showcase";
      drawing = ''<rect x="3" y="4" width="4" height="16" rx="2"/><rect x="10" y="4" width="11" height="7" rx="1.5"/><path d="M10 20v-1.500a4.500 4.500 0 0 1 4.500-4.500h6.500v1.500a4.500 4.500 0 0 1-4.500 4.500z"/>'';
    })
  ];
  nativeBuildInputs = [ makeWrapper ];
  postBuild = ''
    makeWrapper ${lib.getExe program} $out/bin/showcase \
      --set SHOWCASE_COMMAND $out/bin/showcase \
      --set SHOWCASE_SHARE ${share} \
      --prefix PATH : ${
        lib.makeBinPath [
          aquarium
          bash
          bat
          cava
          cbonsai
          coreutils
          desktop-mode
          fastfetch
          pipes-rs
          rmatrix
          util-linux # setpriv
        ]
      }
  '';
  passthru = { inherit share; };
  meta = {
    description = "Terminals of every shape, arranged on the wallpaper, for niri and Ghostty";
    mainProgram = "showcase";
    platforms = lib.platforms.linux;
  };
}
