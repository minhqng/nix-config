{
  lib,
  pkgs,
  ...
}:

# fastfetch: four sections (System, Desktop, Hardware, Connectivity) beside the NixOS
# logomark carved in jade. No boxes: one thin rail runs down from user@host, each section
# branches off it (├── System) and it ends in the colour swatches (╰── ● ● ●).
#
# The logo is rendered at build time (logo.py) from the official logomark (NixOS/branding,
# "NixOS Logo" by Simon Frankau, Tim Cuthbertson and Daniel Baker, CC BY 4.0): faceted
# jade stones, a champagne inlay, a soft halo. It is drawn with the kitty graphics
# protocol, which Ghostty supports. Every module below prints exactly one line, so the
# text's height is known: the logo is six rows shorter, centred beside it, in the columns
# that keep it undistorted (cells are 2.2 times taller than wide).
# A terminal too narrow for both puts the logo above the text (position "auto");
# terminals without graphics (console, SSH, tmux) get the built-in NixOS art (the
# `fastfetch` shell function in shell.nix chooses).
let
  palette = import ../../../theme/mineral-jade.nix;

  cellAspect = 2.2; # JetBrains Mono: 1.32 em high, 0.6 em wide

  sh = text: {
    type = "command";
    shell = lib.getExe pkgs.bash;
    inherit text;
  };

  jq = lib.getExe pkgs.jq;

  generation = ''
    p=/nix/var/nix/profiles/system
    g=$(readlink "$p"); g=''${g#system-}; g=''${g%-link}
    out="$g · Built $(date -d "@$(stat -c %Y "$p-$g-link")" +%F)"
    rev=$(nixos-version --configuration-revision 2>/dev/null)
    case $rev in
      *-dirty) out="$out · ''${rev:0:7}+" ;;
      ?*) out="$out · ''${rev:0:7}" ;;
    esac
    if [ "$(readlink -f /run/current-system)" != "$(readlink -f "$p")" ]; then
      out="$out · Active after reboot"
    fi
    printf '%s' "$out"
  '';

  # Boot loader (from its EFI variable), firmware version and the last boot's duration.
  boot = ''
    loader=$(tail -c +5 /sys/firmware/efi/efivars/LoaderInfo-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f 2>/dev/null | tr -d '\0')
    firmware=$(cat /sys/class/dmi/id/bios_version 2>/dev/null)
    startup=$(systemd-analyze 2>/dev/null | awk 'NR == 1 && / = / {
      sub(/.* = /, ""); sub(/ +$/, ""); if ($0 ~ /^[0-9.]+s$/) printf "%.1f s", $0; else printf "%s", $0 }')
    printf '%s · UEFI %s%s' "''${loader:-UEFI}" "''${firmware:-?}" "''${startup:+ · Startup $startup}"
  '';

  theme = ''
    s=$HOME/.config/dms/settings.json
    name=$(${jq} -r 'if .currentThemeName == "custom" then .customThemeFile else .currentThemeName end' "$s" 2>/dev/null)
    [ -f "$name" ] && name=$(${jq} -r '.name' "$name")
    case $(${lib.getExe pkgs.workstation.desktop-mode}) in light) mode=Light ;; *) mode=Dark ;; esac
    icons=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")
    case $icons in dux-icons*) icons=Dux ;; esac # each pack that Dux makes has a name of its own
    printf '%s · %s · %s Icons' "''${name:-Dux}" "$mode" "''${icons:-Default}"
  '';

  fonts = ''
    ui=$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null | tr -d "'")
    mono=$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null | tr -d "'")
    printf '%s · %s' "$ui" "$mono"
  '';

  # The active input method is marked; with no focused text field there is none.
  inputMethod = ''
    busctl --user status org.fcitx.Fcitx5 >/dev/null 2>&1 || { printf 'Fcitx5 not running'; exit 0; }
    case $(fcitx5-remote -n 2>/dev/null) in
      lotus) printf '○ German (US)  ● Vietnamese (Lotus)' ;;
      keyboard-de-us) printf '● German (US)  ○ Vietnamese (Lotus)' ;;
      *) printf 'German (US) · Vietnamese (Lotus)' ;;
    esac
  '';

  battery = ''
    b=/sys/class/power_supply/BAT0
    [ -r "$b/capacity" ] || { printf 'None'; exit 0; }
    full=$(cat "$b/charge_full" 2>/dev/null || cat "$b/energy_full")
    design=$(cat "$b/charge_full_design" 2>/dev/null || cat "$b/energy_full_design")
    mode=$(sed -n 's/.*\[\([^]]*\)\].*/\1/p' "$b/charge_types" 2>/dev/null)
    profile=$(powerprofilesctl get 2>/dev/null)
    printf '%s%% · %s · Health %s%%%s%s' "$(cat "$b/capacity")" "$(cat "$b/status")" \
      "$((100 * full / design))" "''${mode:+ · $mode charging}" "''${profile:+ · ''${profile^}}"
  '';

  # Connected devices on one line (fastfetch's module prints one line per device).
  bluetooth = ''
    bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' || { printf 'Off'; exit 0; }
    out=
    while read -r _ address name; do
      level=$(bluetoothctl info "$address" 2>/dev/null | sed -n 's/.*Battery Percentage: .*(\([0-9]*\))/\1/p')
      out="$out''${out:+ · }$name''${level:+ $level%}"
    done < <(bluetoothctl devices Connected 2>/dev/null)
    printf '%s' "''${out:-On · No devices}"
  '';

  # The default output by its short name ("Speaker", "Headphones", a headset's name).
  audio = ''
    info=$(wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null) || { printf 'No output'; exit 0; }
    name=$(sed -n 's/.*node\.nick = "\(.*\)"/\1/p' <<<"$info" | head -n 1)
    [ -n "$name" ] || name=$(sed -n 's/.*node\.description = "\(.*\)"/\1/p' <<<"$info" | head -n 1)
    volume=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
    printf '%s · %s%%' "$name" "$(awk '{ printf "%d", $2 * 100 + 0.5 }' <<<"$volume")"
    case $volume in *MUTED*) printf ' · Muted' ;; esac
  '';

  # The lines in the colours of one mode of the theme.
  layouts =
    c:
    let
      # The rail: quieter than the labels (textSecondary), so it links the sections without
      # framing them. Rows hang one column in from it, under their section's name.
      rail = "{#${c.outlineStrong}}";

      section = colour: label: {
        type = "custom";
        format = "${rail}├── {#bold_${colour}}${label}{#}";
      };

      row =
        colour: icon: label: module:
        {
          key = "${rail}│   {#${colour}}${icon}  {#${c.textSecondary}}${label}";
        }
        // module;

      # The space between sections, with the rail running through it.
      blank = {
        type = "custom";
        format = "${rail}│{#}";
      };

      title = {
        type = "title";
        format = "{#${c.jade}}{user-name}{#${c.textMuted}}@{#${c.text}}{host-name}{#}";
      };

      # The end of the rail: the terminal's palette (what the `colors` module prints, which has no
      # way to start a line with the rail).
      swatches = {
        type = "custom";
        format =
          "${rail}╰── "
          + lib.concatMapStringsSep " " (n: "{#38;5;${toString n}}●") (lib.reverseList (lib.range 1 8))
          + "{#}";
      };

      everyday = [
        title
        blank

        (section c.jade "System")
        (row c.jade "" "OS" {
          type = "os";
          format = "{pretty-name} · {arch}";
        })
        (row c.jade "" "Kernel" {
          type = "kernel";
          format = "{sysname} {release}";
        })
        (row c.jade "󰜘" "Generation" (sh generation))
        (row c.jade "󰏖" "Packages" {
          type = "packages";
          format = "{nix-system} System · {nix-user} User";
        })
        (row c.jade "" "Shell" {
          type = "shell";
          format = "{pretty-name} {version} · Starship";
        })
        (row c.jade "󰐥" "Boot" (sh boot))
        (row c.jade "󰅐" "Uptime" {
          type = "uptime";
          format = "{formatted} · Since {boot-time~11,16}";
        })
        blank

        (section c.celadon "Desktop")
        (row c.celadon "" "Session" {
          type = "wm";
          format = "{pretty-name} {version} · {protocol-name} · Dux Shell";
        })
        (row c.celadon "󰉼" "Theme" (sh theme))
        (row c.celadon "" "Fonts" (sh fonts))
        (row c.celadon "" "Terminal" {
          type = "terminal";
          format = "{pretty-name} {version}";
        })
        (row c.celadon "󰌌" "Input" (sh inputMethod))
        (row c.celadon "󰍹" "Display" {
          type = "display";
          compactType = "original-with-refresh-rate"; # all displays on one line
        })
        blank

        (section c.champagne "Hardware")
        (row c.champagne "󰌢" "Host" {
          type = "host";
          format = "{vendor} {name}";
        })
        (row c.champagne "" "CPU" {
          type = "cpu";
          temp = true;
          # "12th Gen Intel(R) Core(TM) i7-12700H" → "i7-12700H"; "Core i7 (Alder Lake-H)" → "Alder Lake-H"
          format = "Core {name~27} · {code-name~9,-1} · {cores-physical}C/{cores-logical}T · {freq-max} · {temperature}";
        })
        (row c.champagne "󰢮" "GPU" {
          type = "gpu";
          format = "{vendor} {name} · {driver}";
        })
        (row c.champagne "󰍛" "Memory" {
          type = "memory";
          format = "{percentage-bar}  {used} / {total}";
        })
        (row c.champagne "󰾴" "Swap" {
          type = "swap";
          format = "{percentage-bar}  {used} / {total} · zram";
        })
        (row c.champagne "󰋊" "Disk" {
          type = "disk";
          folders = "/";
          format = "{size-percentage-bar}  {size-used} / {size-total} · {filesystem}";
        })
        (row c.champagne "󰁹" "Battery" (sh battery))
        blank

        (section c.info "Connectivity")
        (row c.info "" "Wi-Fi" {
          type = "wifi";
          format = "{ssid} · {protocol} · {band} GHz · {signal-quality}";
        })
        (row c.info "󰩟" "Address" {
          type = "localip";
          format = "{ipv4} · {ifname}";
        })
        (row c.info "" "Bluetooth" (sh bluetooth))
        (row c.info "󰕾" "Audio" (sh audio))
        blank

        swatches
      ];

      # What the showcase prints (pkgs/showcase): made to be looked at and shared, so it is short,
      # and leaves out what others need not know: the network's name and address, devices.
      showcase = [
        title
        blank

        (section c.jade "System")
        (row c.jade "" "OS" {
          type = "os";
          format = "{pretty-name~0,11} · {arch}";
        })
        (row c.jade "" "Kernel" {
          type = "kernel";
          format = "{sysname} {release}";
        })
        (row c.jade "󰜘" "Generation" (sh ''
          p=$(readlink /nix/var/nix/profiles/system); p=''${p#system-}
          printf '%s · %s' "''${p%-link}" "$(basename "$(readlink -f /run/current-system)" | cut -c1-8)"
        ''))
        (row c.jade "󰏖" "Packages" {
          type = "packages";
          format = "{all}";
        })
        (row c.jade "󰅐" "Uptime" {
          type = "uptime";
          format = "{formatted}";
        })
        blank

        (section c.celadon "Desktop")
        (row c.celadon "" "Session" {
          type = "wm";
          format = "{pretty-name} {version} · Dux Shell";
        })
        (row c.celadon "󰉼" "Theme" (sh theme))
        (row c.celadon "" "Fonts" {
          type = "custom";
          format = "${palette.fonts.sans} · ${lib.removeSuffix " Nerd Font Mono" palette.fonts.mono}";
        })
        (row c.celadon "" "Terminal" {
          type = "terminal";
          format = "{pretty-name} {version}";
        })
        (row c.celadon "󰍹" "Display" {
          type = "display";
          compactType = "original-with-refresh-rate";
        })
        blank

        (section c.champagne "Hardware")
        (row c.champagne "󰌢" "Host" {
          type = "host";
          format = "{name}";
        })
        (row c.champagne "" "CPU" {
          type = "cpu";
          format = "Core {name~27} · {cores-physical}C/{cores-logical}T";
        })
        (row c.champagne "󰢮" "GPU" {
          type = "gpu";
          format = "{vendor} {name}";
        })
        (row c.champagne "󰍛" "Memory" {
          type = "memory";
          format = "{percentage-bar}  {used} / {total}";
        })
        (row c.champagne "󰋊" "Disk" {
          type = "disk";
          folders = "/";
          format = "{size-percentage-bar}  {size-used} / {size-total}";
        })
        blank

        swatches
      ];
    in
    {
      inherit everyday showcase;
    };

  # The logo: rows shorter than the text, and centred beside it. The lambdas span a 2:√3 box
  # (a regular hexagon's), so this canvas fits them exactly.
  canvas = rows: {
    inherit rows;
    columns = builtins.floor (rows * cellAspect * 1.1547 + 0.5);
  };
  # Six rows shorter, three blank above and below: at the text's full height the logo
  # outweighed it.
  large = canvas (lib.length (layouts palette.dark).everyday - 6);

  logomark = pkgs.fetchurl {
    url = "https://github.com/NixOS/branding/releases/download/nixos-branding-guide-v0.2.0/nixos-logomark-default-flat-minimal.svg";
    hash = "sha256-cH+owxa/WPVmsn1CFsofP6GA+MVdzf2xGVk3cNTp8rk=";
  };

  logo =
    pkgs.runCommand "nixos-logomark-mineral-jade.png"
      {
        nativeBuildInputs = [
          (pkgs.python3.withPackages (ps: [
            ps.numpy
            ps.scipy
            ps.pillow
          ]))
        ];
        palette = builtins.toJSON palette.dark;
        passAsFile = [ "palette" ];
      }
      ''
        python3 -I ${./logo.py} ${logomark} "$palettePath" $out \
          ${toString large.columns} ${toString large.rows} ${toString cellAspect}
      '';
  # A configuration: lines, in the colours of a mode, beside a logo of that size.
  settings = c: modules: size: {
    logo = {
      type = "kitty-direct";
      source = "${logo}";
      width = size.columns;
      height = size.rows;
      position = "auto";
      padding = {
        top = (lib.length modules - size.rows) / 2;
        left = 2;
        right = 5;
      };
      # Built-in art (fallback) in two jade tones.
      color = {
        "1" = c.celadon;
        "2" = c.jade;
      };
    };

    display = {
      separator = "  ";
      disableLinewrap = true;
      # Plain keys, so the bold section names carry the hierarchy.
      brightColor = false;
      color = {
        keys = c.textSecondary;
        output = c.text;
        separator = c.outline;
      };
      key = {
        # The longest key, "│   󰜘  Generation", is 17 columns; values start two after it.
        width = 20;
        type = "string";
      };
      duration.abbreviation = true;
      freq.ndigits = 1;
      size = {
        binaryPrefix = "iec";
        ndigits = 1;
      };
      temp = {
        unit = "C";
        ndigits = 0;
        color = {
          green = c.jade;
          yellow = c.champagne;
          red = c.error;
        };
      };
      percent = {
        # Number and bar, both coloured by level (the bars feed {percentage-bar}).
        type = [
          "num"
          "num-color"
          "bar"
        ];
        ndigits = 0;
        color = {
          green = c.jade;
          yellow = c.champagne;
          red = c.error;
        };
      };
      bar = {
        width = 12;
        char = {
          elapsed = "━";
          total = "─";
        };
        border = null;
        color.total = c.outline;
      };
    };

    inherit modules;
  };

  file = name: value: (pkgs.formats.json { }).generate "fastfetch-${name}.jsonc" value;
  dark = layouts palette.dark;
  light = layouts palette.light;
  small = canvas 17;
in
{
  programs.fastfetch = {
    enable = true;
    settings = settings palette.dark dark.everyday large;
  };

  # The same for the light theme (the `fastfetch` function in shell.nix chooses), and the
  # showcase's shorter one (pkgs/showcase).
  xdg.configFile = {
    "fastfetch/light.jsonc".source = file "light" (settings palette.light light.everyday large);
    "fastfetch/showcase-dark.jsonc".source = file "showcase-dark" (
      settings palette.dark dark.showcase small
    );
    "fastfetch/showcase-light.jsonc".source = file "showcase-light" (
      settings palette.light light.showcase small
    );
  };
}
