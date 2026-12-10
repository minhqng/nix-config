{
  lib,
  pkgs,
  ...
}:

# fastfetch: a boxed, three-part system summary (system / desktop / hardware) beside the
# NixOS snowflake in Mineral Jade.
#
# The logo is the official snowflake (nixos-icons) recoloured to two jade tones and drawn
# with the kitty graphics protocol, which Ghostty supports. It spans exactly the boxed
# rows (box below) and is centred in a canvas whose proportions match the terminal
# cell (JetBrains Mono: cells are 2.2 times taller than wide), so it is not distorted.
# Terminals without graphics (the console, SSH, tmux) get the built-in NixOS art in the
# same colours (the `fastfetch` shell function in shell.nix chooses).
let
  palette = import ../../theme/mineral-jade.nix;
  c = palette.dark;

  # Lines between ╭ and ╰ inclusive; keep in step with `modules` below.
  boxRows = 21;
  logoRows = boxRows;
  logoColumns = 43;
  cellAspect = 2.2; # cell height / width of JetBrains Mono
  logoFill = 0.76; # share of the canvas height the snowflake occupies

  logo =
    pkgs.runCommand "nixos-snowflake-mineral-jade.png"
      {
        nativeBuildInputs = [
          pkgs.librsvg
          pkgs.imagemagick
        ];
      }
      ''
        # Light lambdas: pale jade; dark lambdas: deep jade (same gradient structure).
        sed -e 's/#699ad7/#86BBAE/g; s/#7eb1dd/#98C8BC/g; s/#7ebae4/#B3DCD1/g' \
            -e 's/#415e9a/#2B6456/g; s/#4a6baf/#367565/g; s/#5277c3/#468978/g' \
            ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg > jade.svg
        rsvg-convert --width 1600 jade.svg --output jade.png
        magick jade.png -trim +repage trimmed.png

        height=$(magick identify -format %h trimmed.png)
        canvas_h=$(awk -v h="$height" -v f=${toString logoFill} 'BEGIN { printf "%d", h / f }')
        canvas_w=$(awk -v h="$canvas_h" -v c=${toString logoColumns} -v r=${toString logoRows} -v a=${toString cellAspect} \
          'BEGIN { printf "%d", h * c / (r * a) }')
        magick trimmed.png -background none -gravity center -extent "''${canvas_w}x''${canvas_h}" \
          -strip -define png:compression-level=9 $out
      '';

  section = colour: label: {
    type = "custom";
    format = "{#${c.textMuted}}├─ {#${colour}}${label} {#${c.outline}}${
      lib.strings.replicate (56 - lib.stringLength label) "─"
    }{#}";
  };

  row =
    colour: icon: label: module:
    {
      key = "{#${c.textMuted}}│ {#${colour}}${icon}  ${label}";
      keyColor = colour;
    }
    // module;

  sh = text: {
    type = "command";
    shell = lib.getExe pkgs.bash;
    inherit text;
  };

  jq = lib.getExe pkgs.jq;

  generation = ''
    p=/nix/var/nix/profiles/system
    g=$(readlink "$p"); g=''${g#system-}; g=''${g%-link}
    out="$g · built $(date -d "@$(stat -c %Y "$p-$g-link")" +%F)"
    rev=$(nixos-version --configuration-revision 2>/dev/null)
    case $rev in
      *-dirty) out="$out · ''${rev:0:7}+" ;;
      ?*) out="$out · ''${rev:0:7}" ;;
    esac
    if [ "$(readlink -f /run/current-system)" != "$(readlink -f "$p")" ]; then
      out="$out · active after reboot"
    fi
    printf '%s' "$out"
  '';

  theme = ''
    s=$HOME/.config/dms/settings.json
    name=$(${jq} -r 'if .currentThemeName == "custom" then .customThemeFile else .currentThemeName end' "$s" 2>/dev/null)
    [ -f "$name" ] && name=$(${jq} -r '.name' "$name")
    mode=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null | tr -d "'")
    case $mode in prefer-light) mode=light ;; *) mode=dark ;; esac
    font=$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null | tr -d "'")
    printf '%s · %s · %s' "''${name:-Dux}" "$mode" "$font"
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
    [ -r "$b/capacity" ] || { printf 'none'; exit 0; }
    full=$(cat "$b/charge_full" 2>/dev/null || cat "$b/energy_full")
    design=$(cat "$b/charge_full_design" 2>/dev/null || cat "$b/energy_full_design")
    printf '%s%% · %s · health %s%% · %s' "$(cat "$b/capacity")" "$(cat "$b/status")" \
      "$((100 * full / design))" "$(powerprofilesctl get 2>/dev/null || echo 'no profile')"
  '';
in
{
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "kitty-direct";
        source = "${logo}";
        width = logoColumns;
        height = logoRows;
        padding = {
          top = 1; # the title line
          left = 1;
          right = 4;
        };
        # Built-in art (fallback) in the snowflake's two tones.
        color = {
          "1" = "#468978";
          "2" = c.jade;
        };
      };

      display = {
        separator = "  ";
        disableLinewrap = true;
        color = {
          keys = c.jade;
          output = c.text;
          separator = c.outline;
        };
        key = {
          width = 17;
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
          ndigits = 0;
          color = {
            green = c.jade;
            yellow = c.champagne;
            red = c.error;
          };
        };
        bar = {
          width = 10;
          char = {
            elapsed = "━";
            total = "─";
          };
          border = null;
          color.total = c.outline;
        };
      };

      modules = [
        {
          type = "title";
          format = "{#${c.jade}}{user-name}{#${c.textMuted}}@{#${c.text}}{host-name}{#}";
        }
        {
          type = "custom";
          format = "{#${c.textMuted}}╭─ {#${c.jade}}system {#${c.outline}}${lib.strings.replicate 50 "─"}{#}";
        }
        (row c.jade "" "OS" {
          type = "os";
          format = "{pretty-name} · {arch}";
        })
        (row c.jade "󰌢" "Host" {
          type = "host";
          format = "{vendor} {name}";
        })
        (row c.jade "" "Kernel" {
          type = "kernel";
          format = "{sysname} {release}";
        })
        (row c.jade "" "Generation" (sh generation))
        (row c.jade "󰏖" "Packages" {
          type = "packages";
          format = "{nix-system} system · {nix-user} user";
        })
        (row c.jade "󰅐" "Uptime" {
          type = "uptime";
          format = "{formatted}";
        })

        (section c.info "desktop")
        (row c.info "" "Session" {
          type = "wm";
          format = "{pretty-name} {version} · {protocol-name} · Dux Shell";
        })
        (row c.info "󰉼" "Theme" (sh theme))
        (row c.info "" "Terminal" {
          type = "terminal";
          format = "{pretty-name} {version}";
        })
        (row c.info "󰌌" "Input" (sh inputMethod))
        (row c.info "󰍹" "Display" {
          type = "display";
          key = "{#${c.textMuted}}│ {#${c.info}}󰍹  {type}";
          format = "{width}×{height} @ {refresh-rate} Hz · ×{scale-factor} · {inch}″";
        })

        (section c.champagne "hardware")
        (row c.champagne "" "CPU" {
          type = "cpu";
          temp = true;
          # "12th Gen Intel(R) Core(TM) i7-12700H" → "i7-12700H"
          format = "{name~27} · {cores-physical}C/{cores-logical}T ({core-types}) · {freq-max} · {temperature}";
        })
        (row c.champagne "󰢮" "GPU" {
          type = "gpu";
          format = "{vendor} {name} · {driver}";
        })
        (row c.champagne "" "Memory" {
          type = "memory";
          format = "{percentage-bar} {used} / {total}";
        })
        (row c.champagne "󰋊" "Disk" {
          type = "disk";
          folders = "/";
          format = "{size-percentage-bar} {size-used} / {size-total} · {filesystem}";
        })
        (row c.champagne "󰁹" "Battery" (sh battery))
        (row c.champagne "" "Wi-Fi" {
          type = "wifi";
          format = "{ssid} · {protocol} · {band} GHz · {signal-quality}";
        })
        {
          type = "custom";
          format = "{#${c.textMuted}}╰${lib.strings.replicate 59 "─"}{#}";
        }
        {
          type = "colors";
          symbol = "circle";
          paddingLeft = 3;
        }
      ];
    };
  };
}
