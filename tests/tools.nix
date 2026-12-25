{ pkgs, self }:

# Behaviour of the repository's command-line tools that needs no session: the font importer
# (copying, idempotence, listing, removal), what the touchpad gestures make of awkward hands,
# the showcase's arrangement and programs, the terminal's settings on battery, and the
# interactive shell with the user's files. The others run in the VM tests.
let
  host = self.nixosConfigurations.inspiron-7620;
  user = host.config.home-manager.users.${host.config.workstation.user.name};
  inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) import-windows-fonts showcase;
in
pkgs.runCommand "tools"
  {
    nativeBuildInputs = [
      import-windows-fonts
      pkgs.fontconfig.bin
      pkgs.python3
      pkgs.sqlite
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
    python3 ${./showcase-windows.py} ${../pkgs/showcase/showcase.py} \
      ${../modules/home/desktop/niri.kdl} ${showcase}/bin/showcase
    # (The build's own bash has no line editing.)
    PATH=${pkgs.bashInteractive}/bin:$PATH GHOSTTY_RESOURCES_DIR=${user.programs.ghostty.package}/share/ghostty \
      python3 ${./interactive-shell.py} ${user.home-files}

    # The calendar runs from login only when it holds something, or when that cannot be told.
    calendar=$XDG_DATA_HOME/dankcal/dankcal.db
    in_use=${host.config.systemd.user.services.dcal.serviceConfig.ExecCondition}
    if $in_use; then echo "no calendar, but it would start"; exit 1; fi
    mkdir -p "$(dirname "$calendar")"
    sqlite3 "$calendar" "CREATE TABLE accounts(id); CREATE TABLE calendars(id); CREATE TABLE events(id); CREATE TABLE tasks(id)"
    if $in_use; then echo "an empty calendar would start"; exit 1; fi
    sqlite3 "$calendar" "INSERT INTO tasks VALUES (1)"
    $in_use
    sqlite3 "$calendar" "DELETE FROM tasks; DROP TABLE accounts"
    $in_use

    # Ghostty's trail: off on battery, back on mains, and asked again when UPower comes back.
    mkdir stub
    cat >stub/gdbus <<'EOF'
    #!${pkgs.runtimeShell}
    echo "The name org.freedesktop.UPower is owned by :1.5"; sleep 1
    echo "PropertiesChanged ('org.freedesktop.UPower', {'OnBattery': <true>}, @as [])"; sleep 1
    echo "PropertiesChanged ('org.freedesktop.UPower', {'OnBattery': <false>}, @as [])"; sleep 1
    touch $HOME/on-battery
    echo "The name org.freedesktop.UPower is owned by :1.9"; sleep 1
    EOF
    cat >stub/busctl <<'EOF'
    #!${pkgs.runtimeShell}
    case $* in
      get-property*) [ -e $HOME/on-battery ] && echo "b true" || echo "b false" ;;
      *reload-config*) ([ -e $HOME/.config/ghostty/power.conf ] && echo off || echo on) >>$HOME/reloads ;;
    esac
    EOF
    chmod +x stub/*
    PATH=$PWD/stub:$PATH bash ${../pkgs/terminal-power/terminal-power.sh}
    [ "$(tr '\n' ' ' <$HOME/reloads)" = "off on off " ] || { cat $HOME/reloads; exit 1; }
    grep -qx "custom-shader =" $HOME/.config/ghostty/power.conf
    echo "terminal-power: off on battery, on on mains, asked again after a restart of UPower"
    touch $out
  ''
