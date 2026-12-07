_:

let
  mineralJade = import ../../../../assets/theme/mineral-jade.nix;
in
{
  programs.umbriel = {
    enable = true;

    settings = {
      general = {
        xwayland = true;
      };

      environment = {
        TERMINAL = "ghostty";
        NIXOS_OZONE_WL = "1";
      };

      # Verified internal panel (BOE 0x09d5, 3072x1920): 150% scale at [0, 0].
      output.eDP-1 = {
        mode = "3072x1920@60.001";
        scale = 1.5;
        position = [
          0
          0
        ];
        focus_at_startup = true;
      };

      # Calibrated external ASUS VG34VQL3A ultrawide using verified EDID 99.982 Hz mode at 1.0x scale.
      output."ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353" = {
        mode = "3440x1440@99.982";
        scale = 1.0;
        position = [
          2048
          0
        ];
        bit_depth = 8;
      };

      colors = mineralJade.umbrielColors;

      appearance = {
        prefer_no_csd = true;
        border_width = 2;
        outer_border_width = 0;
        corner_radius = 11;
        drag_opacity = 0.85;
        opaque_fullscreen = true;

        blur = {
          enabled = true;
          optimized = true;
          passes = 2;
          radius = 4;
          noise = 0.015;
          brightness = 0.92;
          contrast = 0.94;
          saturation = 1.08;
        };

        shadow = {
          enabled = true;
          softness = 12;
          offset_x = 0;
          offset_y = 4;
        };

        tab_bar = {
          font = "Inter Medium 10";
          height = 24;
          hide_when_single = true;
          style = "titles";
          title_align = "center";
          padding = 8;
          tab_gap = 2;
          corner_radius = 6;
        };
      };

      animation = {
        enabled = true;
        duration_ms = 160;
        curve = "standard";

        beziers = {
          standard = [
            0.2
            0.0
            0.0
            1.0
          ];
          exit = [
            0.4
            0.0
            1.0
            1.0
          ];
        };

        windows_in = {
          enabled = true;
          duration_ms = 160;
          curve = "standard";
          style = "popin";
          scale = 0.94;
        };

        windows_out = {
          enabled = true;
          duration_ms = 120;
          curve = "exit";
          style = "fade";
        };

        windows_move = {
          enabled = true;
          duration_ms = 180;
          curve = "standard";
        };

        windows_resize = {
          enabled = true;
          duration_ms = 160;
          curve = "standard";
        };

        windows_opacity = {
          enabled = true;
          duration_ms = 120;
          curve = "standard";
        };

        workspaces = {
          enabled = true;
          style = "slide";
          duration_ms = 180;
          curve = "standard";
        };

        overview = {
          enabled = true;
          duration_ms = 180;
          curve = "standard";
        };

        scratchpad = {
          enabled = true;
          duration_ms = 160;
          curve = "standard";
          dim = 0.55;
          blur = false;
        };

        dialogs = {
          enabled = true;
          duration_ms = 140;
          curve = "standard";
          dim = 0.35;
        };

        border = {
          enabled = true;
          duration_ms = 100;
          curve = "standard";
        };

        dim_unfocused = {
          enabled = false;
          dim = 0.0;
        };

        layers.enabled = false;
        windows_drag.physics = false;
      };

      layout = {
        mode = "scrolling";
        gap = 8;

        struts = {
          left = 4;
          right = 4;
          top = 2;
          bottom = 4;
        };

        extent_presets = [
          0.333
          0.5
          0.667
        ];

        scrolling = {
          default_extent_fraction = 0.5;
          center_underfull_strip = true;
          center_focused = "on_overflow";
          center_on_overview_select = true;
          scroll_step = 60;
        };

        tabs = {
          default_display = "normal";
          middle_click_closes = true;
          scroll_switches_tabs = true;
          wrap_focus = true;
        };
      };

      input = {
        keyboard = {
          layout = "us";
          variant = "";
          repeat_rate = 35;
          repeat_delay = 320;
          numlock_toggle = true;
        };

        touchpad = {
          enabled = true;
          tap = true;
          tap_and_drag = true;
          drag_lock = "timeout";
          natural_scroll = true;
          disable_while_typing = true;
          scroll_method = "two_finger";
          click_method = "clickfinger";

          gestures = {
            three_finger = {
              up = "workspaces";
              down = "workspaces";
              left = "workspaces";
              right = "workspaces";
            };
            four_finger = {
              up = "overview";
              down = "overview_spread";
              left = "none";
              right = "none";
            };
          };
        };
      };

      scratchpad = [
        {
          name = "terminal";
          spawn_when_empty = "ghostty --class=com.mitchellh.ghostty.scratchpad --gtk-single-instance=false";
          hide_when_empty = true;
          proportional_size = true;
          modal = true;
          sticky = false;
        }
        {
          name = "stash";
          hide_when_empty = true;
          proportional_size = true;
          modal = true;
          sticky = false;
        }
      ];

      # Defining [keybinds] replaces Umbriel's built-in table; keep every core action explicit and collision-free.
      keybinds = {
        # Shell surfaces & tools
        "Mod" = "spawn noctalia msg panel-toggle launcher";
        "Mod+D" = {
          action = "spawn noctalia msg panel-toggle launcher";
          repeat = false;
        };
        "Mod+Period" = "spawn noctalia msg panel-toggle launcher /emo";
        "Mod+V" = "spawn noctalia msg panel-toggle clipboard";
        "Mod+S" = "spawn noctalia msg panel-toggle control-center";
        "Mod+N" = "spawn noctalia msg panel-toggle control-center notifications";
        "Mod+Comma" = {
          action = "spawn noctalia msg settings-toggle";
          repeat = false;
        };
        "Mod+Slash" = {
          action = "cheatsheet-toggle";
          repeat = false;
        };
        "Mod+Ctrl+Escape" = {
          action = "spawn noctalia msg session lock";
          repeat = false;
        };
        "Mod+Escape" = "spawn noctalia msg panel-toggle session";
        "Mod+Shift+Escape" = {
          action = "shortcuts-inhibit-toggle";
          allow_when_inhibited = true;
          repeat = false;
        };

        # Primary applications
        "Mod+Return" = {
          action = "spawn ghostty";
          repeat = false;
        };
        "Mod+B" = {
          action = "spawn firefox";
          repeat = false;
        };
        "Mod+C" = {
          action = "spawn code";
          repeat = false;
        };
        "Mod+E" = {
          action = "spawn luciole";
          repeat = false;
        };
        "Mod+Shift+S" = {
          action = "spawn missioncenter";
          repeat = false;
        };

        # Screenshots & pixel loupe
        "Print" = {
          action = "spawn noctalia msg screenshot-region";
          repeat = false;
        };
        "Shift+Print" = {
          action = "spawn noctalia msg screenshot-fullscreen";
          repeat = false;
        };
        "Alt+Print" = {
          action = "spawn noctalia msg screenshot-window";
          repeat = false;
        };
        "Mod+Shift+A" = {
          action = "spawn noctalia msg screenshot-region --annotate";
          repeat = false;
        };
        "Mod+Ctrl+Print" = {
          action = "spawn noctalia msg color-pick";
          repeat = false;
        };

        # Window lifecycle
        "Mod+Q" = {
          action = "window-close";
          repeat = false;
        };
        "Mod+Shift+Q" = {
          action = "window-kill";
          repeat = false;
        };

        # Window switcher
        "Alt+Tab" = "spawn noctalia msg window-switcher hold";
        "Alt+Shift+Tab" = "spawn noctalia msg window-switcher hold reverse";

        # Hardware audio & backlight (available while locked)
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
        "XF86AudioMicMute" = {
          action = "spawn noctalia msg mic-mute";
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

        # Focus & directional move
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
        "Mod+Shift+H" = "column-move-left";
        "Mod+Shift+J" = "window-move-down";
        "Mod+Shift+K" = "window-move-up";
        "Mod+Shift+L" = "column-move-right";

        # Multi-monitor navigation & transfers
        "Mod+Alt+H" = "output-focus-left";
        "Mod+Alt+L" = "output-focus-right";
        "Mod+Alt+Left" = "output-focus-left";
        "Mod+Alt+Right" = "output-focus-right";
        "Mod+Alt+Shift+H" = "column-move-to-output-left";
        "Mod+Alt+Shift+L" = "column-move-to-output-right";
        "Mod+Alt+Shift+Left" = "column-move-to-output-left";
        "Mod+Alt+Shift+Right" = "column-move-to-output-right";

        # Window states
        "Mod+Shift+F" = {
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

        # Scrolling extents, columns, and tabs
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        "Mod+Shift+C" = {
          action = "column-center";
          repeat = false;
        };
        "Mod+Ctrl+H" = "window-modify-primary-extent -0.05";
        "Mod+Ctrl+L" = "window-modify-primary-extent +0.05";
        "Mod+Ctrl+J" = "window-modify-secondary-extent -0.05";
        "Mod+Ctrl+K" = "window-modify-secondary-extent +0.05";
        "Mod+Ctrl+Left" = "window-modify-primary-extent -0.05";
        "Mod+Ctrl+Right" = "window-modify-primary-extent +0.05";
        "Mod+Ctrl+Down" = "window-modify-secondary-extent -0.05";
        "Mod+Ctrl+Up" = "window-modify-secondary-extent +0.05";
        "Mod+Minus" = "window-modify-primary-extent -0.05";
        "Mod+Equal" = "window-modify-primary-extent +0.05";
        "Mod+Ctrl+Minus" = "window-modify-secondary-extent -0.05";
        "Mod+Ctrl+Equal" = "window-modify-secondary-extent +0.05";
        "Mod+BracketLeft" = "window-consume-or-expel-left";
        "Mod+BracketRight" = "window-consume-or-expel-right";
        "Mod+Ctrl+Comma" = "window-consume-from-left";
        "Mod+Ctrl+Period" = "window-consume-from-right";
        "Mod+T" = {
          action = "column-toggle-tabbed";
          repeat = false;
        };
        "Mod+Shift+Period" = "column-focus-tab-next";
        "Mod+Shift+Comma" = "column-focus-tab-previous";

        # Wheel & zoom
        "Mod+WheelUp" = "window-focus-left";
        "Mod+WheelDown" = "window-focus-right";
        "Mod+Ctrl+WheelUp" = "zoom-in";
        "Mod+Ctrl+WheelDown" = "zoom-out";

        # Overview & Workspaces
        "Mod+O" = {
          action = "overview-toggle";
          repeat = false;
        };
        "Mod+Shift+O" = {
          action = "overview-toggle spread";
          repeat = false;
        };
        "Mod+Page_Up" = "workspace-previous";
        "Mod+Page_Down" = "workspace-next";
        "Mod+Shift+Page_Up" = "window-move-to-workspace-previous";
        "Mod+Shift+Page_Down" = "window-move-to-workspace-next";
        "Mod+Apostrophe" = "workspace-focus-last";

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

        # Scratchpads: dedicated terminal on Mod+Grave; general stash on Mod+Space
        "Mod+Grave" = "scratchpad-toggle terminal";
        "Mod+Space" = "scratchpad-toggle stash";
        "Mod+Shift+Space" = {
          action = "window-move-to-scratchpad stash";
          repeat = false;
        };
        "Mod+Ctrl+Space" = {
          action = "window-restore-from-scratchpad stash";
          repeat = false;
        };
        "Mod+Tab" = "scratchpad-focus-next stash";
      };

      window_rule = [
        { blur = true; }
        {
          match.app_id = "^com\\.mitchellh\\.ghostty\\.scratchpad$";
          default_scratchpad = "terminal";
          default_floating = true;
          default_floating_size = {
            width = 0.72;
            height = 0.68;
          };
          default_position = {
            x = 0;
            y = 0;
            anchor = "center";
          };
        }
        {
          match.app_id = "^com\\.mitchellh\\.ghostty$";
          default_scrolling_extent = 0.5;
        }
        {
          match.app_id = "^(firefox|brave-origin|com\\.brave\\.Origin)$";
          default_scrolling_extent = 0.667;
        }
        {
          match.app_id = "^(code|Code|code-url-handler|jetbrains-studio|ONLYOFFICE)$";
          default_scrolling_extent = 0.667;
        }
        {
          match.app_id = "^(ai\\.storyteller\\.pdfcraft|dev\\.noctalia\\.luciole)$";
          default_scrolling_extent = 0.5;
        }
        {
          match.app_id = "^([Pp]odman[- ]?[Dd]esktop|zoom|Zoom)$";
          default_scrolling_extent = 0.667;
        }
        {
          match.app_id = "^dev\\.noctalia\\.luciole-chooser$";
          default_floating = true;
          default_floating_size = {
            width = 0.62;
            height = 0.72;
          };
        }
        {
          match.app_id = "^io\\.missioncenter\\.MissionCenter$";
          default_floating = true;
          default_floating_size = {
            width = 0.68;
            height = 0.72;
          };
        }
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
          match.app_id = "^org\\.gnome\\.seahorse\\.Application$";
          default_floating = true;
          default_floating_size = {
            width = 0.52;
            height = 0.64;
          };
        }
        {
          match.app_id = "^(org\\.fcitx\\.fcitx5-config-qt|org\\.fcitx\\.Fcitx5\\.Addon\\.Lotus\\.Settings)$";
          default_floating = true;
          default_floating_size = {
            width = 0.50;
            height = 0.60;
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
          match.app_id = "^(\\.)?virt-manager(-wrapped)?$";
          allow_shortcuts_inhibit = false;
        }
      ];

      # Exclude transparent capsule bar surfaces from compositor blur; blur floating panels/notifications/OSD.
      layer_rule = [
        {
          match.namespace = ''^noctalia-(notification|panel|attached-panel|osd|desktop-widget-[^"]*)$'';
          blur = true;
          blur_ignore_alpha = 0.4;
          blur_popups = true;
        }
        {
          match.namespace = "^noctalia-(notification|panel|attached-panel|osd)$";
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
}
