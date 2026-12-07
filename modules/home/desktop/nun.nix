{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  luciolePkg = inputs.luciole.packages.${system}.default;
  noctaliaBin = lib.getExe config.programs.noctalia.package;

  # Trigger automatic idle suspend on battery only; leave AC idle awake by default.
  batterySuspendScript = pkgs.writeShellScript "noctalia-battery-idle-suspend" ''
    if ! ${pkgs.systemd}/bin/systemd-ac-power; then
      exec ${noctaliaBin} msg session lock-and-suspend
    fi
  '';
in
{
  imports = [
    inputs.umbriel.homeModules.default
    inputs.noctalia.homeModules.default
    inputs.luciole.homeModules.default
  ];

  # Systemd user integration for Noctalia is owned exclusively by profiles/desktop-nun.nix
  # targeting umbriel-session.target; keep HM systemd integration disabled to avoid duplicate units.
  programs = {
    noctalia = {
      enable = true;
      systemd.enable = false;
      checkConfig = true;

      settings = {
        shell = {
          polkit_agent = true;
          launch_apps_as_systemd_services = true;
          umbriel_overview_type_to_launch_enabled = true;
        };

        lockscreen = {
          enabled = true;
          lock_before_suspend = true;
          grace_period_seconds = 0;
          # Disabled until hardware fingerprint support matches Goodix 27c6:639c.
          fingerprint = false;
        };

        system.monitor.enabled = true;

        idle = {
          behavior_order = [
            "lock"
            "screen-off"
            "suspend"
          ];

          behavior = {
            lock = {
              enabled = true;
              timeout = 300;
              action = "lock";
            };

            screen-off = {
              enabled = true;
              timeout = 600;
              action = "screen_off";
            };

            suspend = {
              enabled = true;
              timeout = 1200;
              action = "command";
              command = "${batterySuspendScript}";
            };
          };
        };

        theme = {
          mode = "dark";
          source = "builtin";
          builtin = "Catppuccin";

          templates = {
            # Opt-in templates stay empty so Ghostty and editor configs remain Home Manager-owned.
            enable_builtin_templates = true;
            builtin_ids = [ ];
            enable_community_templates = true;
            community_ids = [ ];
          };
        };
      };
    };

    luciole = {
      enable = true;
      package = luciolePkg;
    };

    umbriel = {
      enable = true;

      settings = {
        general = {
          xwayland = true;
        };

        environment = {
          TERMINAL = "ghostty";
          NIXOS_OZONE_WL = "1";
        };

        # Verified internal panel (BOE 0x09d5, 3072x1920): initialize at 150% scale.
        output.eDP-1 = {
          scale = 1.5;
          focus_at_startup = true;
        };

        appearance = {
          prefer_no_csd = true;
          border_width = 2;
          corner_radius = 10;

          blur = {
            enabled = true;
            optimized = true;
            passes = 2;
            radius = 3;
            noise = 0.02;
            brightness = 0.9;
            contrast = 0.9;
            saturation = 1.1;
          };
        };

        input = {
          keyboard = {
            layout = "us";
            variant = "";
            numlock_toggle = true;
          };

          touchpad = {
            enabled = true;
            tap = true;
            tap_and_drag = true;
          };
        };

        layout = {
          extent_presets = [
            0.333
            0.5
            0.667
          ];

          scrolling.default_extent_fraction = 0.5;
        };

        # Defining [keybinds] replaces Umbriel's built-in table, so keep the complete baseline intact.
        keybinds = {
          "Mod" = "spawn noctalia msg panel-toggle launcher";
          "Mod+Return" = {
            action = "spawn ghostty";
            repeat = false;
          };
          "Mod+S" = "spawn noctalia msg panel-toggle control-center";
          "Mod+V" = "spawn noctalia msg panel-toggle clipboard";
          "Mod+Alt+Comma" = "spawn noctalia msg settings-toggle";
          "Mod+Shift+A" = "spawn noctalia msg screenshot-region --annotate";
          "Mod+Alt+L" = {
            action = "spawn noctalia msg session lock";
            repeat = false;
          };
          "Mod+Escape" = "spawn noctalia msg panel-toggle session";
          "Mod+Shift+Escape" = {
            action = "shortcuts-inhibit-toggle";
            allow_when_inhibited = true;
            repeat = false;
          };
          "Mod+Q" = {
            action = "window-close";
            repeat = false;
          };

          "Alt+Tab" = "spawn noctalia msg window-switcher hold";
          "Alt+Shift+Tab" = "spawn noctalia msg window-switcher hold reverse";

          "XF86AudioRaiseVolume" = {
            action = "spawn noctalia msg volume-up";
            allow_when_locked = true;
          };
          "XF86AudioLowerVolume" = {
            action = "spawn noctalia msg volume-down";
            allow_when_locked = true;
          };
          "XF86AudioMute" = {
            action = "spawn noctalia msg volume-mute";
            allow_when_locked = true;
            repeat = false;
          };
          "XF86AudioPlay" = {
            action = "spawn noctalia msg media toggle";
            allow_when_locked = true;
            repeat = false;
          };
          "XF86AudioNext" = {
            action = "spawn noctalia msg media next";
            allow_when_locked = true;
          };
          "XF86AudioPrev" = {
            action = "spawn noctalia msg media previous";
            allow_when_locked = true;
          };
          "XF86MonBrightnessUp" = {
            action = "spawn noctalia msg brightness-up";
            allow_when_locked = true;
          };
          "XF86MonBrightnessDown" = {
            action = "spawn noctalia msg brightness-down";
            allow_when_locked = true;
          };

          "Mod+Left" = "window-focus-left";
          "Mod+Down" = "window-focus-down";
          "Mod+Up" = "window-focus-up";
          "Mod+Right" = "window-focus-right";
          "Mod+H" = "window-focus-left";
          "Mod+J" = "window-focus-down";
          "Mod+K" = "window-focus-up";
          "Mod+L" = "window-focus-right";
          "Mod+F1" = "window-focus-next";
          "Mod+Shift+Left" = "column-move-left";
          "Mod+Shift+Down" = "window-move-down";
          "Mod+Shift+Up" = "window-move-up";
          "Mod+Shift+Right" = "column-move-right";

          "Mod+T" = {
            action = "window-toggle-floating";
            repeat = false;
          };
          "Mod+Shift+T" = {
            action = "window-focus-switch-floating";
            repeat = false;
          };
          "Mod+P" = {
            action = "window-toggle-pinned";
            repeat = false;
          };
          "Mod+M" = {
            action = "window-toggle-maximize-to-edges";
            repeat = false;
          };
          "Mod+F" = {
            action = "window-toggle-fullscreen";
            repeat = false;
          };
          "Mod+Ctrl+F" = {
            action = "window-toggle-maximize";
            repeat = false;
          };
          "Mod+Alt+F" = {
            action = "window-toggle-windowed-fullscreen";
            repeat = false;
          };
          "Mod+R" = "window-cycle-primary-extent";
          "Mod+Shift+R" = "window-cycle-primary-extent-back";
          "Mod+Minus" = "window-modify-primary-extent -0.02";
          "Mod+Equal" = "window-modify-primary-extent +0.02";
          "Mod+Ctrl+Minus" = "window-modify-secondary-extent -0.02";
          "Mod+Ctrl+Equal" = "window-modify-secondary-extent +0.02";
          "Mod+Comma" = "window-consume-left";
          "Mod+Period" = "window-consume-right";
          "Mod+Ctrl+Comma" = "window-consume-from-left";
          "Mod+Ctrl+Period" = "window-consume-from-right";
          "Mod+W" = {
            action = "column-toggle-tabbed";
            repeat = false;
          };
          "Mod+Alt+Right" = "column-focus-tab-next";
          "Mod+Alt+Left" = "column-focus-tab-previous";
          "Mod+WheelUp" = "window-focus-left";
          "Mod+WheelDown" = "window-focus-right";
          "Mod+Ctrl+WheelUp" = "zoom-in";
          "Mod+Ctrl+WheelDown" = "zoom-out";
          "Mod+O" = {
            action = "overview-toggle";
            repeat = false;
          };

          "Mod+1" = "workspace-switch 1";
          "Mod+2" = "workspace-switch 2";
          "Mod+3" = "workspace-switch 3";
          "Mod+4" = "workspace-switch 4";
          "Mod+5" = "workspace-switch 5";
          "Mod+6" = "workspace-switch 6";
          "Mod+7" = "workspace-switch 7";
          "Mod+8" = "workspace-switch 8";
          "Mod+9" = "workspace-switch 9";
          "Mod+Shift+1" = "window-move-to-workspace 1";
          "Mod+Shift+2" = "window-move-to-workspace 2";
          "Mod+Shift+3" = "window-move-to-workspace 3";
          "Mod+Shift+4" = "window-move-to-workspace 4";
          "Mod+Shift+5" = "window-move-to-workspace 5";
          "Mod+Shift+6" = "window-move-to-workspace 6";
          "Mod+Shift+7" = "window-move-to-workspace 7";
          "Mod+Shift+8" = "window-move-to-workspace 8";
          "Mod+Shift+9" = "window-move-to-workspace 9";

          "Mod+Shift+Space" = {
            action = "window-move-to-scratchpad";
            repeat = false;
          };
          "Mod+Space" = "scratchpad-toggle";
          "Mod+Ctrl+Space" = {
            action = "window-restore-from-scratchpad";
            repeat = false;
          };
          "Mod+Tab" = "scratchpad-focus-next";
        };

        window_rule = [
          { blur = true; }
          {
            match.app_id = "^dev\\.noctalia\\.Noctalia$";
            default_floating = true;
            default_floating_size_px = {
              width = 1020;
              height = 900;
            };
          }
          {
            match.app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
            default_floating = true;
            default_floating_size_px = {
              width = 800;
              height = 600;
            };
          }
          {
            match.app_id = "^dev\\.noctalia\\.UmbrielShortcuts$";
            default_floating = true;
            default_floating_size_px = {
              width = 940;
              height = 640;
            };
          }
          {
            match.title = "^(Picture-in-Picture|Picture in picture)$";
            default_floating = true;
            default_maximize = false;
            default_position = {
              x = 20;
              y = 20;
              anchor = "bottom_right";
            };
          }
          {
            match.app_id = "^virt-manager$";
            allow_shortcuts_inhibit = false;
          }
        ];

        layer_rule = [
          {
            match.namespace = ''^noctalia-(bar-[^"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^"]*)$'';
            blur = true;
            blur_ignore_alpha = 0.4;
            blur_popups = true;
          }
          {
            match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
            blur_optimized = false;
          }
        ];

        hot_corners.top_left = {
          enabled = true;
          delay_ms = 500;
          action = "overview-open";
        };
      };
    };
  };
}
