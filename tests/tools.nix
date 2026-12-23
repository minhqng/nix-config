{ pkgs, self }:

# Behaviour of the repository's command-line tools that needs no session: the font importer
# (copying, idempotence, listing, removal) and what the touchpad gestures make of awkward
# hands. The others run in the VM tests.
let
  inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) import-windows-fonts;
in
pkgs.runCommand "tools"
  {
    nativeBuildInputs = [
      import-windows-fonts
      pkgs.fontconfig.bin
      pkgs.python3
    ];
    FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ ]; };
  }
  ''
    export HOME=$TMPDIR XDG_DATA_HOME=$TMPDIR/data XDG_CACHE_HOME=$TMPDIR/cache
    dest=$XDG_DATA_HOME/fonts/windows

    # A "Windows fonts" folder: a font, a symlinked font, and a non-font file.
    mkdir src
    cp ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans.ttf src/
    ln -s ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSerif.ttf src/DejaVuSerif.ttf
    echo "not a font" > src/desktop.ini

    import-windows-fonts src | tee log
    grep -q "imported 2 new font file(s)" log
    grep -q "2 families available" log
    # Symlinks are followed and copied as regular files (ONLYOFFICE skips symlinked fonts),
    # world-readable; nothing else is copied.
    [ -f $dest/DejaVuSerif.ttf ] && [ ! -L $dest/DejaVuSerif.ttf ]
    [ "$(stat -c %a $dest/DejaVuSans.ttf)" = 644 ]
    [ ! -e $dest/desktop.ini ]

    import-windows-fonts src > log2
    grep -q "imported 0 new font file(s)" log2
    [ "$(import-windows-fonts --list)" = "$(printf 'DejaVu Sans\nDejaVu Serif')" ]

    import-windows-fonts --remove
    [ ! -e $dest ]
    [ -z "$(import-windows-fonts --list)" ]

    python3 ${./touchpad-frames.py} ${../pkgs/touchpad-gestures/touchpad-gestures.py}
    touch $out
  ''
