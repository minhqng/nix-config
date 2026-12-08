{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.atelier.fastfetch;
  jsonFormat = pkgs.formats.json { };

  signatureLogo = ../../assets/terminal/mineral-flake.txt;
  compactLogo = ../../assets/terminal/mineral-flake-compact.txt;

  padKey =
    width: label:
    let
      len = builtins.stringLength label;
      padLen = if width > len then width - len else 0;
      spaces = lib.concatStrings (builtins.genList (_: " ") padLen);
    in
    "${label}${spaces}";

  detectColsSnippet = ''
    cols="''${COLUMNS:-}"
    if [[ -z "$cols" ]] && [[ -t 1 ]]; then
      { sz=$(stty size <&3 2>/dev/null) || sz=""; } 3>&1
      if [[ -n "$sz" ]]; then
        cols="''${sz#* }"
      fi
    fi
    cols="''${cols:-100}"
  '';

  disabledOtherPackageManagers = [
    "am"
    "apk"
    "appimage"
    "brew"
    "cards"
    "choco"
    "crux"
    "dpkg"
    "emerge"
    "eopkg"
    "flatpak"
    "guix"
    "hpkg"
    "kiss"
    "linglong"
    "lpkg"
    "lpkgbuild"
    "macports"
    "mport"
    "moss"
    "nix-default"
    "opkg"
    "pacman"
    "pacstall"
    "paludis"
    "pisi"
    "pkg"
    "pkgsrc"
    "pkgtool"
    "porg"
    "rpm"
    "rum"
    "scoop"
    "snap"
    "soar"
    "sorcery"
    "winget"
    "xbps"
  ];

  # Avoid scanning every system-*-link in the common case where booted == current.
  generationCmd = pkgs.writeShellScript "atelier-nixos-gen" ''
    readlink_bin="${pkgs.coreutils}/bin/readlink"
    b="$("$readlink_bin" -f /run/booted-system 2>/dev/null || true)"
    c="$("$readlink_bin" -f /run/current-system 2>/dev/null || true)"
    s="$("$readlink_bin" /nix/var/nix/profiles/system 2>/dev/null || true)"
    cur="''${s#system-}"
    cur="''${cur%-link}"
    if [ -n "$b" ] && [ "$b" = "$c" ]; then
      printf 'Gen %s (booted · active)\n' "''${cur:-?}"
    else
      bg=""
      cg=""
      for l in /nix/var/nix/profiles/system-*-link; do
        [ -e "$l" ] || continue
        t="$("$readlink_bin" -f "$l" 2>/dev/null || true)"
        n="''${l##*/system-}"
        n="''${n%-link}"
        [ "$t" = "$b" ] && bg="$n"
        [ "$t" = "$c" ] && cg="$n"
      done
      printf 'Booted %s · Active %s\n' "''${bg:-?}" "''${cg:-''${cur:-?}}"
    fi
  '';

  generationCmdPlain = pkgs.writeShellScript "atelier-nixos-gen-plain" ''
    readlink_bin="${pkgs.coreutils}/bin/readlink"
    b="$("$readlink_bin" -f /run/booted-system 2>/dev/null || true)"
    c="$("$readlink_bin" -f /run/current-system 2>/dev/null || true)"
    s="$("$readlink_bin" /nix/var/nix/profiles/system 2>/dev/null || true)"
    cur="''${s#system-}"
    cur="''${cur%-link}"
    if [ -n "$b" ] && [ "$b" = "$c" ]; then
      printf 'Gen %s (booted, active)\n' "''${cur:-?}"
    else
      bg=""
      cg=""
      for l in /nix/var/nix/profiles/system-*-link; do
        [ -e "$l" ] || continue
        t="$("$readlink_bin" -f "$l" 2>/dev/null || true)"
        n="''${l##*/system-}"
        n="''${n%-link}"
        [ "$t" = "$b" ] && bg="$n"
        [ "$t" = "$c" ] && cg="$n"
      done
      printf 'Booted %s, Active %s\n' "''${bg:-?}" "''${cg:-''${cur:-?}}"
    fi
  '';

  batteryHealthCmd = pkgs.writeShellScript "atelier-battery-health" ''
    awk_bin="${pkgs.gawk}/bin/awk"
    for d in /sys/class/power_supply/BAT*; do
      [ -d "$d" ] || continue
      cycles="$(cat "$d/cycle_count" 2>/dev/null || echo 0)"
      if [ -r "$d/charge_full" ] && [ -r "$d/charge_full_design" ]; then
        f="$(cat "$d/charge_full")"
        des="$(cat "$d/charge_full_design")"
        "$awk_bin" -v f="$f" -v d="$des" -v c="$cycles" '
          BEGIN {
            if (d > 0) {
              printf "%.0f%% (%.0f / %.0f mAh design)", (f / d) * 100, f / 1000, d / 1000
              if (c + 0 > 0) printf " · %d cycles", c + 0
              printf "\n"
            }
          }'
        exit 0
      elif [ -r "$d/energy_full" ] && [ -r "$d/energy_full_design" ]; then
        f="$(cat "$d/energy_full")"
        des="$(cat "$d/energy_full_design")"
        "$awk_bin" -v f="$f" -v d="$des" -v c="$cycles" '
          BEGIN {
            if (d > 0) {
              printf "%.0f%% (%.1f / %.1f Wh design)", (f / d) * 100, f / 1000000, d / 1000000
              if (c + 0 > 0) printf " · %d cycles", c + 0
              printf "\n"
            }
          }'
        exit 0
      fi
    done
  '';

  powerProfileCmd = pkgs.writeShellScript "atelier-power-profile" ''
    if command -v powerprofilesctl >/dev/null 2>&1; then
      powerprofilesctl get 2>/dev/null || true
    fi
  '';

  baseDisplay = {
    separator = "  ";
    showErrors = false;
    disableLinewrap = true;
    color = {
      keys = "bright_black";
      title = "green";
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
        green = "green";
        yellow = "yellow";
        red = "red";
      };
    };
    percent = {
      ndigits = 0;
      color = {
        green = "green";
        yellow = "yellow";
        red = "red";
      };
    };
  };

  signatureLogoCfg = {
    type = "file";
    source = "${signatureLogo}";
    padding = {
      top = 2;
      left = 2;
      right = 4;
    };
    color = {
      "1" = "green";
      "2" = "cyan";
      "3" = "yellow";
      "4" = "bright_black";
    };
  };

  compactLogoCfg = {
    type = "file";
    source = "${compactLogo}";
    padding = {
      top = 1;
      left = 1;
      right = 3;
    };
    color = {
      "1" = "green";
      "2" = "cyan";
      "3" = "yellow";
      "4" = "bright_black";
    };
  };

  titleModule = {
    type = "title";
    format = "{user-name-colored}{at-symbol-colored}{host-name-colored}";
    color = {
      user = "green";
      at = "bright_black";
      host = "default";
    };
  };

  signatureSettings = {
    logo = signatureLogoCfg;
    display = baseDisplay;
    modules = [
      titleModule
      "break"
      {
        type = "custom";
        format = "{#green}SYSTEM{#}";
      }
      {
        type = "os";
        key = padKey 10 "OS";
        format = "{pretty-name} · {arch}";
      }
      {
        type = "kernel";
        key = padKey 10 "Kernel";
        format = "{sysname} {release}";
      }
      {
        type = "command";
        key = padKey 10 "System";
        text = "${generationCmd}";
      }
      {
        type = "uptime";
        key = padKey 10 "Uptime";
        format = "{formatted}";
      }
      {
        type = "de";
        key = padKey 10 "Desktop";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "wm";
        key = padKey 10 "Session";
        format = "{pretty-name}{?version} {version}{?}{?protocol-name} · {protocol-name}{?}";
      }
      {
        type = "shell";
        key = padKey 10 "Shell";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminal";
        key = padKey 10 "Terminal";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "packages";
        key = padKey 10 "Packages";
        disabled = disabledOtherPackageManagers;
        format = "{nix-system} nix-system{?nix-user} · {nix-user} nix-user{?}";
      }
      "break"
      {
        type = "custom";
        format = "{#cyan}HARDWARE{#}";
      }
      {
        type = "cpu";
        key = padKey 10 "CPU";
        format = "{name} ({cores-physical}C/{cores-logical}T)";
      }
      {
        type = "gpu";
        key = padKey 10 "GPU";
        format = "{name}{?driver} · {driver}{?}";
      }
      {
        type = "memory";
        key = padKey 10 "Memory";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "btrfs";
        key = padKey 10 "Storage";
        format = "{used} / {total} ({used-percentage}) · btrfs ({name})";
      }
      {
        type = "display";
        key = padKey 10 "Display";
        format = "{width}x{height} @ {refresh-rate} Hz{?scale-factor} · {scale-factor}x{?}";
      }
      {
        type = "battery";
        key = padKey 10 "Battery";
        format = "{capacity} · {status}";
      }
      {
        type = "wifi";
        key = padKey 10 "Network";
        format = "{inf-desc} · {protocol} · {signal-quality}";
      }
      "break"
      {
        type = "colors";
        symbol = "circle";
      }
    ];
  };

  compactSettings = {
    logo = compactLogoCfg;
    display = baseDisplay // {
      separator = " ";
    };
    modules = [
      titleModule
      "break"
      {
        type = "custom";
        format = "{#green}SYSTEM{#}";
      }
      {
        type = "os";
        key = padKey 9 "OS";
        format = "{pretty-name}";
      }
      {
        type = "kernel";
        key = padKey 9 "Kernel";
        format = "{sysname} {release}";
      }
      {
        type = "command";
        key = padKey 9 "System";
        text = "${generationCmd}";
      }
      {
        type = "de";
        key = padKey 9 "Desktop";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "wm";
        key = padKey 9 "Session";
        format = "{pretty-name}{?protocol-name} · {protocol-name}{?}";
      }
      {
        type = "shell";
        key = padKey 9 "Shell";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminal";
        key = padKey 9 "Terminal";
        format = "{pretty-name}{?version} {version}{?}";
      }
      "break"
      {
        type = "custom";
        format = "{#cyan}HARDWARE{#}";
      }
      {
        type = "cpu";
        key = padKey 9 "CPU";
        format = "{name}";
      }
      {
        type = "gpu";
        key = padKey 9 "GPU";
        format = "{name}{?driver} · {driver}{?}";
      }
      {
        type = "memory";
        key = padKey 9 "Memory";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "btrfs";
        key = padKey 9 "Storage";
        format = "{used} / {total} ({used-percentage})";
      }
      {
        type = "display";
        key = padKey 9 "Display";
        format = "{width}x{height}@{refresh-rate} · {scale-factor}x";
      }
      {
        type = "battery";
        key = padKey 9 "Battery";
        format = "{capacity} · {status}";
      }
      {
        type = "wifi";
        key = padKey 9 "Network";
        format = "{protocol} · {signal-quality}";
      }
    ];
  };

  narrowSettings = {
    logo.type = "none";
    display = baseDisplay // {
      separator = " ";
    };
    modules = [
      {
        type = "title";
        format = "{#green}◆ MINHQNG{#} {#bright_black}·{#} {user-name}@{host-name}";
      }
      "break"
      {
        type = "custom";
        format = "{#green}SYSTEM{#}";
      }
      {
        type = "os";
        key = padKey 9 "OS";
        format = "{pretty-name}";
      }
      {
        type = "kernel";
        key = padKey 9 "Kernel";
        format = "{release}";
      }
      {
        type = "command";
        key = padKey 9 "System";
        text = "${generationCmd}";
      }
      {
        type = "de";
        key = padKey 9 "Desktop";
        format = "{pretty-name}";
      }
      {
        type = "wm";
        key = padKey 9 "Session";
        format = "{pretty-name}{?protocol-name} · {protocol-name}{?}";
      }
      {
        type = "shell";
        key = padKey 9 "Shell";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminal";
        key = padKey 9 "Terminal";
        format = "{pretty-name}{?version} {version}{?}";
      }
      "break"
      {
        type = "custom";
        format = "{#cyan}HARDWARE{#}";
      }
      {
        type = "cpu";
        key = padKey 9 "CPU";
        format = "{name}";
      }
      {
        type = "gpu";
        key = padKey 9 "GPU";
        format = "{name}{?driver} · {driver}{?}";
      }
      {
        type = "memory";
        key = padKey 9 "Memory";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "btrfs";
        key = padKey 9 "Storage";
        format = "{used} / {total} ({used-percentage})";
      }
      {
        type = "display";
        key = padKey 9 "Display";
        format = "{width}x{height}@{refresh-rate} · {scale-factor}x";
      }
      {
        type = "battery";
        key = padKey 9 "Battery";
        format = "{capacity} · {status}";
      }
      {
        type = "wifi";
        key = padKey 9 "Network";
        format = "{protocol} · {signal-quality}";
      }
    ];
  };

  plainSettings = {
    logo.type = "none";
    display = {
      separator = "  ";
      showErrors = false;
      disableLinewrap = true;
      pipe = true;
      duration.abbreviation = true;
      freq.ndigits = 1;
      size = {
        binaryPrefix = "iec";
        ndigits = 1;
      };
      percent.ndigits = 0;
    };
    modules = [
      {
        type = "title";
        format = "MINHQNG | {user-name}@{host-name}";
      }
      "break"
      {
        type = "custom";
        format = "SYSTEM";
      }
      {
        type = "os";
        key = padKey 10 "OS";
        format = "{pretty-name}, {arch}";
      }
      {
        type = "kernel";
        key = padKey 10 "Kernel";
        format = "{sysname} {release}";
      }
      {
        type = "command";
        key = padKey 10 "System";
        text = "${generationCmdPlain}";
      }
      {
        type = "uptime";
        key = padKey 10 "Uptime";
        format = "{formatted}";
      }
      {
        type = "de";
        key = padKey 10 "Desktop";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "wm";
        key = padKey 10 "Session";
        format = "{pretty-name}{?version} {version}{?}{?protocol-name} ({protocol-name}){?}";
      }
      {
        type = "shell";
        key = padKey 10 "Shell";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminal";
        key = padKey 10 "Terminal";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "packages";
        key = padKey 10 "Packages";
        disabled = disabledOtherPackageManagers;
        format = "{nix-system} nix-system{?nix-user}, {nix-user} nix-user{?}";
      }
      "break"
      {
        type = "custom";
        format = "HARDWARE";
      }
      {
        type = "cpu";
        key = padKey 10 "CPU";
        format = "{name} ({cores-physical}C/{cores-logical}T)";
      }
      {
        type = "gpu";
        key = padKey 10 "GPU";
        format = "{name}{?driver}, {driver}{?}";
      }
      {
        type = "memory";
        key = padKey 10 "Memory";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "btrfs";
        key = padKey 10 "Storage";
        format = "{used} / {total} ({used-percentage}), btrfs ({name})";
      }
      {
        type = "display";
        key = padKey 10 "Display";
        format = "{width}x{height} @ {refresh-rate} Hz{?scale-factor} ({scale-factor}x){?}";
      }
      {
        type = "battery";
        key = padKey 10 "Battery";
        format = "{capacity}, {status}";
      }
      {
        type = "wifi";
        key = padKey 10 "Network";
        format = "{inf-desc}, {protocol}, {signal-quality}";
      }
    ];
  };

  fullSettings = {
    logo = signatureLogoCfg;
    display = baseDisplay;
    modules = [
      titleModule
      "break"
      {
        type = "custom";
        format = "{#green}SYSTEM{#}";
      }
      {
        type = "os";
        key = padKey 12 "OS";
        format = "{pretty-name}{?build-id} · {build-id}{?} · {arch}";
      }
      {
        type = "host";
        key = padKey 12 "Host";
        format = "{?vendor}{vendor} {?}{name}";
      }
      {
        type = "kernel";
        key = padKey 12 "Kernel";
        format = "{sysname} {release} · {version}";
      }
      {
        type = "command";
        key = padKey 12 "System";
        text = "${generationCmd}";
      }
      {
        type = "uptime";
        key = padKey 12 "Uptime";
        format = "{formatted} · since {boot-time}";
      }
      {
        type = "de";
        key = padKey 12 "Desktop";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "wm";
        key = padKey 12 "Session";
        format = "{pretty-name}{?version} {version}{?}{?protocol-name} · {protocol-name}{?}";
      }
      {
        type = "shell";
        key = padKey 12 "Shell";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminal";
        key = padKey 12 "Terminal";
        format = "{pretty-name}{?version} {version}{?}";
      }
      {
        type = "terminalfont";
        key = padKey 12 "Term Font";
        format = "{name}{?size} · {size}pt{?}";
      }
      {
        type = "packages";
        key = padKey 12 "Packages";
        format = "{all} total{?nix-system} · {nix-system} nix-system{?}{?nix-user} · {nix-user} nix-user{?}{?nix-default} · {nix-default} nix-default{?}{?flatpak-all} · {flatpak-all} flatpak{?}";
      }
      "break"
      {
        type = "custom";
        format = "{#cyan}HARDWARE{#}";
      }
      {
        type = "cpu";
        key = padKey 12 "CPU";
        temp = true;
        format = "{name} · {cores-physical}C/{cores-logical}T{?freq-max} · {freq-max}{?}{?temperature} · {temperature}{?}";
      }
      {
        type = "gpu";
        key = padKey 12 "GPU";
        temp = true;
        driverSpecific = true;
        format = "{name}{?driver} · {driver}{?}{?type} ({type}){?}{?frequency} · {frequency}{?}{?shared-total} · {shared-total} shared{?}{?temperature} · {temperature}{?}";
      }
      {
        type = "memory";
        key = padKey 12 "Memory";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "swap";
        key = padKey 12 "Swap";
        format = "{used} / {total} ({percentage})";
      }
      {
        type = "btrfs";
        key = padKey 12 "Root Pool";
        format = "{used} / {total} ({used-percentage}) · btrfs ({name}, {allocated-percentage} alloc)";
      }
      {
        type = "physicaldisk";
        key = padKey 12 "Physical SSD";
        hideVirtual = true;
        hideUnused = true;
        temp = true;
        format = "{name} · {size}{?interconnect} · {interconnect}{?}{?physical-type} {physical-type}{?}{?temperature} · {temperature}{?}";
      }
      {
        type = "display";
        key = padKey 12 "Display";
        format = "{name} ({type}) · {width}x{height} @ {refresh-rate} Hz{?scale-factor} · {scale-factor}x{?}";
      }
      {
        type = "battery";
        key = padKey 12 "Battery";
        temp = true;
        format = "{capacity} · {status}{?time-formatted} · {time-formatted}{?}{?temperature} · {temperature}{?}";
      }
      {
        type = "command";
        key = padKey 12 "Bat Health";
        text = "${batteryHealthCmd}";
      }
      {
        type = "command";
        key = padKey 12 "Power Prof";
        text = "${powerProfileCmd}";
      }
      {
        type = "wifi";
        key = padKey 12 "Wi-Fi";
        format = "{inf-desc} · {protocol} · {signal-quality}{?rx-rate} · ↓{rx-rate}{?}{?tx-rate}/↑{tx-rate} Mbps{?}{?security} · {security}{?}";
      }
      "break"
      {
        type = "colors";
        symbol = "circle";
      }
    ];
  };

  ffPkg = pkgs.writeShellApplication {
    name = "ff";
    runtimeInputs = [
      config.programs.fastfetch.package
      pkgs.coreutils
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
      mode="auto"
      extra_args=()

      for arg in "$@"; do
        case "$arg" in
          --plain) mode="plain" ;;
          --narrow) mode="narrow" ;;
          --compact) mode="compact" ;;
          --signature|--daily) mode="signature" ;;
          --full) mode="full" ;;
          *) extra_args+=("$arg") ;;
        esac
      done

      is_plain_env=false
      if [[ ! -t 1 || -n "''${NO_COLOR:-}" || "''${TERM:-}" == "dumb" ]]; then
        is_plain_env=true
      fi

      if [[ "$mode" == "plain" ]] || { [[ "$mode" == "auto" ]] && [[ "$is_plain_env" == true ]]; }; then
        exec fastfetch --config "$config_dir/profiles/plain.jsonc" --pipe "''${extra_args[@]}"
      fi

      if [[ "$mode" == "full" ]]; then
        exec "${ffFullPkg}/bin/fffull" "''${extra_args[@]}"
      fi

      ${detectColsSnippet}

      if [[ "$mode" == "auto" ]]; then
        if (( cols >= 90 )); then
          mode="signature"
        elif (( cols >= 68 )); then
          mode="compact"
        else
          mode="narrow"
        fi
      fi

      case "$mode" in
        signature) exec fastfetch --config "$config_dir/config.jsonc" "''${extra_args[@]}" ;;
        compact) exec fastfetch --config "$config_dir/profiles/compact.jsonc" "''${extra_args[@]}" ;;
        narrow) exec fastfetch --config "$config_dir/profiles/narrow.jsonc" "''${extra_args[@]}" ;;
      esac
    '';
  };

  ffFullPkg = pkgs.writeShellApplication {
    name = "fffull";
    runtimeInputs = [
      config.programs.fastfetch.package
      pkgs.coreutils
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"

      if [[ ! -t 1 || -n "''${NO_COLOR:-}" || "''${TERM:-}" == "dumb" ]]; then
        exec fastfetch --config "$config_dir/profiles/full.jsonc" --logo none --pipe "$@"
      fi

      ${detectColsSnippet}

      if (( cols < 90 )); then
        exec fastfetch --config "$config_dir/profiles/full.jsonc" --logo none "$@"
      fi

      exec fastfetch --config "$config_dir/profiles/full.jsonc" "$@"
    '';
  };
in
{
  options.atelier.fastfetch.welcome.enable = lib.mkEnableOption ''
    optional automatic Fastfetch welcome rendering on local top-level interactive Ghostty shells
  '';

  config = {
    programs.fastfetch = {
      enable = true;
      settings = signatureSettings;
    };

    xdg.configFile = {
      "fastfetch/logos/mineral-flake.txt".source = signatureLogo;
      "fastfetch/logos/mineral-flake-compact.txt".source = compactLogo;
      "fastfetch/profiles/compact.jsonc".source =
        jsonFormat.generate "fastfetch-compact.jsonc" compactSettings;
      "fastfetch/profiles/narrow.jsonc".source =
        jsonFormat.generate "fastfetch-narrow.jsonc" narrowSettings;
      "fastfetch/profiles/plain.jsonc".source = jsonFormat.generate "fastfetch-plain.jsonc" plainSettings;
      "fastfetch/profiles/full.jsonc".source = jsonFormat.generate "fastfetch-full.jsonc" fullSettings;
    };

    home.packages = [
      ffPkg
      ffFullPkg
    ];

    programs.bash.initExtra = lib.mkIf cfg.welcome.enable ''
      if [[ $- == *i* && -t 1 && -z "''${NO_COLOR:-}" && "''${TERM:-}" != "dumb" && -z "''${__ATELIER_WELCOME_SHOWN:-}" ]] \
        && [[ "''${TERM_PROGRAM:-}" == "ghostty" && -n "''${WAYLAND_DISPLAY:-''${DISPLAY:-}}" ]] \
        && [[ -z "''${SSH_CONNECTION:-''${SSH_CLIENT:-''${SSH_TTY:-}}}" && -z "''${TMUX:-}" && "''${SHLVL:-1}" -le 1 ]]; then
        __ATELIER_WELCOME_SHOWN=1
        ff
      fi
    '';
  };
}
