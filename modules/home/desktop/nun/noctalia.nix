{
  config,
  lib,
  pkgs,
  ...
}:

let
  mineralJade = import ../../../../assets/theme/mineral-jade.nix;
  userPrefs = import ../../../../home/minhqng/preferences.nix;
  wallpapersDir = ../../../../assets/wallpapers;
  noctaliaBin = lib.getExe config.programs.noctalia.package;
  nixLogoSvg = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg";

  # Trigger automatic idle suspend on battery only; leave AC idle awake by default.
  batterySuspendScript = pkgs.writeShellScript "noctalia-battery-idle-suspend" ''
    if ! ${pkgs.systemd}/bin/systemd-ac-power; then
      exec ${noctaliaBin} msg session lock-and-suspend
    fi
  '';
in
{
  # Systemd user integration for Noctalia is owned exclusively by profiles/desktop-nun.nix
  # targeting umbriel-session.target; keep HM systemd integration disabled to avoid duplicate units.
  programs.noctalia = {
    enable = true;
    systemd.enable = false;
    checkConfig = true;

    customPalettes = {
      inherit (mineralJade.palettes)
        MineralJade
        Glacier
        AurumSlate
        ;
    };

    settings = {
      theme = {
        mode = "dark";
        source = "custom";
        custom_palette = "MineralJade";
        pure_black_dark = false;

        templates = {
          # Sync Mineral Jade colors to Luciole only; Ghostty and editor configs remain Home Manager-owned.
          enable_builtin_templates = true;
          builtin_ids = [ "luciole" ];
          enable_community_templates = true;
          community_ids = [ ];
        };
      };

      shell = {
        polkit_agent = true;
        launch_apps_as_systemd_services = true;
        umbriel_overview_type_to_launch_enabled = true;
        setup_wizard_enabled = false;

        font_family = "Inter";
        corner_radius_scale = 1.6;
        time_format = "{:%H:%M}";
        date_format = "%a %d %b %Y";
        show_location = true;

        button_borders = true;
        input_borders = true;
        popup_borders = true;
        card_borders = true;
        show_close_buttons = false;
        popup_shadows = true;
        circular_avatar = false;

        animation = {
          enabled = true;
          speed = 1.15;
        };

        shadow = {
          direction = "down";
          alpha = 0.45;
        };

        panel = {
          transparency_mode = "soft";
          borders = true;
          border_color = "outline_variant";
          border_width = 1.0;
          shadow = true;
          floating_layer = "overlay";
          floating_offset = 8;
          launcher_placement = "floating";
          launcher_position = "center";
          clipboard_placement = "floating";
          clipboard_position = "center";
          control_center_placement = "attached";
          control_center_position = "auto";
          wallpaper_placement = "attached";
          wallpaper_position = "auto";
          session_placement = "floating";
          session_position = "center";
          open_near_click_control_center = true;
          open_near_click_wallpaper = true;
          list_item_background = false;
          wallpaper_show_names = true;
        };

        launcher = {
          layout = "full";
          width = 760;
          search_position = "top";
          default_view = "recent";
          categories = true;
          category_icons_only = false;
          show_navigation_labels = true;
          show_settings_button = false;
          show_session_button = true;
          show_icons = true;
          show_app_origin_indicator = true;
          compact = false;
          app_grid = false;
          colorize_icons = false;
          show_app_actions = true;
          track_usage = true;
          sort_by_usage = true;
          auto_paste = "auto";
          provider_prefix = "/";

          providers = {
            calculator = {
              prefix = "calc";
              global = true;
            };
            emoji = {
              prefix = "emo";
              global = false;
            };
            panels = {
              prefix = "pan";
              global = false;
            };
            session = {
              prefix = "session";
              global = false;
            };
            wallpaper = {
              prefix = "wall";
              global = false;
            };
            windows = {
              prefix = "win";
              global = false;
            };
          };
        };

        window_switcher = {
          style = "carousel";
          mru = true;
          show_caption = true;
          show_count = true;
          show_app_icon = true;
          colorize_icons = false;
        };

        screenshot = {
          save_to_file = true;
          format = "png";
          copy_to_clipboard = true;
          freeze_screen = true;
          confirm_region = false;
          show_region_hint = true;
          show_region_dimensions = true;
          annotate = false;
        };
      };

      wallpaper = {
        enabled = true;
        fill_mode = "crop";
        fill_color = "surface";
        directory = "${wallpapersDir}/edp-1";
        per_monitor_directories = true;
        transition = [ "fade" ];
        transition_duration = 450;
        transition_on_startup = false;
        sync_transitions = true;

        default.path = "${wallpapersDir}/edp-1/01-mineral.webp";

        monitor = {
          eDP-1.directory = "${wallpapersDir}/edp-1";
          HDMI-A-1.directory = "${wallpapersDir}/hdmi-a-1";
        };

        automation.enabled = false;
      };

      # Maintainable explicit location preference defined in home/minhqng/preferences.nix.
      location = userPrefs.weatherLocation;

      weather = {
        enabled = true;
        refresh_minutes = 30;
        unit = "metric";
        effects = true;
      };

      system.monitor = {
        enabled = true;
        cpu_poll_seconds = 3.0;
        memory_poll_seconds = 3.0;
        network_poll_seconds = 2.0;
        disk_poll_seconds = 30.0;
        gpu_poll_seconds = 10.0;
      };

      dock.enabled = false;

      bar = {
        order = [ "default" ];

        default = {
          position = "top";
          layer = "top";
          reserve_space = true;
          thickness = 34;
          margin_edge = 5;
          margin_ends = 10;
          padding = 4;
          widget_spacing = 6;

          background_opacity = 0.0;
          compositor_blur = false;
          shadow = false;
          border_width = 0.0;

          font_scale = 0.90;
          font_weight = 500;
          hover_highlight = true;
          show_tooltip = true;

          capsule = true;
          capsule_thickness = 0.86;
          capsule_padding = 8;
          capsule_fill = "surface_container";
          capsule_opacity = 0.95;
          capsule_border = "outline_variant";
          capsule_border_width = 1.0;

          dead_zone.click_through = true;

          start = [
            "launcher"
            "workspaces"
            "taskbar"
            "active_window"
          ];
          center = [
            "sysmon_ram"
            "clock"
            "weather"
          ];
          end = [
            "privacy"
            "tray"
            "group:net_io"
            "group:connectivity"
            "battery"
            "notifications"
            "control-center"
          ];

          capsule_group = [
            {
              id = "net_io";
              members = [
                "sysmon_rx"
                "sysmon_tx"
              ];
              fill = "surface_container";
              border = "outline_variant";
              border_width = 1.0;
              padding = 9.0;
              opacity = 0.95;
              widget_spacing = 8;
            }
            {
              id = "connectivity";
              members = [
                "network"
                "bluetooth"
                "volume"
              ];
              fill = "surface_container";
              border = "outline_variant";
              border_width = 1.0;
              padding = 9.0;
              opacity = 0.95;
              widget_spacing = 8;
            }
          ];

          # Compact internal panel layout keeps ~50% free top edge and omits active_window + upload rate.
          monitor.eDP-1 = {
            start = [
              "launcher"
              "workspaces"
              "taskbar"
            ];
            end = [
              "privacy"
              "tray"
              "sysmon_rx"
              "group:connectivity"
              "battery"
              "notifications"
              "control-center"
            ];
          };
        };
      };

      widget = {
        launcher = {
          custom_image = nixLogoSvg;
          custom_image_colorize = true;
          color = "primary";
          actions = {
            left = "panel-toggle launcher";
            right = "panel-toggle wallpaper";
          };
        };

        workspaces = {
          style = "regular";
          show_labels = false;
          hide_when_empty = true;
          pill_scale = 0.9;
          active_pill_size = 2.2;
          inactive_pill_size = 0.8;
          focused_color = "primary";
          occupied_color = "secondary";
          empty_color = "surface_container";
          urgent_color = "error";
          focused_output_only = true;
        };

        taskbar = {
          only_active_workspace = true;
          show_all_outputs = false;
          group_by_workspace = true;
          hide_empty_workspaces = true;
          show_workspace_label = false;
          workspace_group_capsule = false;
          group_single_icon_per_app = true;
          show_active_indicator = true;
          active_indicator_color = "primary";
          show_window_title = false;
          prefer_symbolic_icons = false;
          icon_scale = 0.92;
          pinned = [ ];
        };

        active_window = {
          display = "text_only";
          min_length = 48;
          max_length = 220;
          title_scroll = "on_hover";
          show_empty_label = false;
          color = "on_surface_variant";
          capsule_fill = "surface";
          capsule_opacity = 0.86;
          capsule_border = "outline_variant";
        };

        sysmon_ram = {
          type = "sysmon";
          stat = "ram_used";
          visualization = "none";
          show_value = true;
          label_show_units = true;
          label_min_width = 56;
          show_glyph = true;
          highlight_color = "tertiary";
          color = "on_surface";
          icon_color = "secondary";
          actions = {
            left = "panel-toggle control-center system";
            right = "exec missioncenter";
          };
        };

        clock = {
          anchor = true;
          format = "{:%H:%M}  {:%a %d %b}";
          tooltip_format = "{:%A, %d %B %Y}";
          color = "on_surface";
          actions.left = "panel-toggle control-center calendar";
        };

        weather = {
          max_length = 140;
          show_condition = true;
          show_temperature = true;
          color = "on_surface_variant";
          icon_color = "primary";
        };

        privacy = {
          hide_inactive = true;
          icon_spacing = 6;
          active_color = "tertiary";
        };

        tray = {
          drawer = true;
          glyph_position = "before";
          hide_passive = true;
          drawer_columns = 3;
          drawer_item_size = 20;
        };

        sysmon_rx = {
          type = "sysmon";
          stat = "net_rx";
          visualization = "none";
          network_speed_unit = "auto";
          network_speed_compact = true;
          network_speed_decimal_places = 1;
          show_value = true;
          label_min_width = 42;
          color = "on_surface_variant";
          icon_color = "primary";
          highlight_color = "primary";
          actions.left = "panel-toggle control-center network";
        };

        sysmon_tx = {
          type = "sysmon";
          stat = "net_tx";
          visualization = "none";
          network_speed_unit = "auto";
          network_speed_compact = true;
          network_speed_decimal_places = 1;
          show_value = true;
          label_min_width = 42;
          color = "on_surface_variant";
          icon_color = "secondary";
          highlight_color = "secondary";
          actions.left = "panel-toggle control-center network";
        };

        network = {
          show_label = false;
          vpn_status = "replace";
        };

        bluetooth = {
          show_label = false;
          hide_when_adapter_off = true;
          hide_when_no_connected_device = true;
        };

        volume = {
          device = "output";
          show_glyph = true;
          show_label = false;
          mute_color = "error";
        };

        battery = {
          display_mode = "glyph";
          show_label = true;
          label_content = "percent";
          warning_color = "tertiary";
        };

        notifications = {
          hide_when_no_unread = false;
          actions = {
            left = "panel-toggle control-center notifications";
            right = "notification-dnd-toggle";
          };
        };

        control-center = {
          glyph = "adjustments-horizontal";
          color = "on_surface";
          actions = {
            left = "panel-toggle control-center";
            right = "panel-toggle session";
          };
        };
      };

      notification = {
        enable_daemon = true;
        show_app_name = true;
        show_actions = true;
        show_progress_bar = true;
        position = "top_right";
        layer = "top";
        width = 360;
        background_opacity = 0.94;
        border = true;
        border_color = "outline_variant";
        border_width = 1.0;
        follow_focused_output = true;
        offset_x = 12;
        offset_y = 10;
        newest_on_edge = true;
        collapse_on_dismiss = true;
        keep_dismissed_in_history = true;
        group_by_app = true;
        colorize_icons = false;
      };

      osd = {
        orientation = "horizontal";
        position = "bottom_center";
        hide_delay_ms = 1400;
        background_opacity = 0.94;
        border = true;
        border_color = "outline_variant";
        border_width = 1.0;
        follow_focused_output = true;
        offset_x = 12;
        offset_y = 16;
      };

      lockscreen = {
        enabled = true;
        lock_before_suspend = true;
        grace_period_seconds = 0;
        # Disabled until hardware fingerprint support matches Goodix 27c6:639c.
        fingerprint = false;
        blurred_desktop = false;
        transition = [ "fade" ];
        transition_duration = 250;
        edge_smoothness = 0.25;
        blur_intensity = 0.35;
        tint_intensity = 0.45;
        tint_color = "surface";
      };

      lockscreen_widgets = {
        enabled = true;
        schema_version = 2;
        widget_order = [
          "clock_edp"
          "clock_hdmi"
          "lockscreen-login-box@eDP-1"
          "lockscreen-login-box@HDMI-A-1"
        ];

        widget = {
          clock_edp = {
            type = "clock";
            output = "eDP-1";
            placement_width = 2048.0;
            placement_height = 1280.0;
            cx = 1024.0;
            cy = 340.0;
            box_width = 460.0;
            box_height = 170.0;
            rotation = 0.0;
            enabled = true;
            settings = {
              clock_style = "digital";
              format = "{:%H:%M}\n{:%A, %d %b}";
              center_text = true;
              background = false;
              color = "on_surface";
              shadow = true;
            };
          };

          clock_hdmi = {
            type = "clock";
            output = "HDMI-A-1";
            placement_width = 3440.0;
            placement_height = 1440.0;
            cx = 1720.0;
            cy = 400.0;
            box_width = 520.0;
            box_height = 190.0;
            rotation = 0.0;
            enabled = true;
            settings = {
              clock_style = "digital";
              format = "{:%H:%M}\n{:%A, %d %b}";
              center_text = true;
              background = false;
              color = "on_surface";
              shadow = true;
            };
          };

          "lockscreen-login-box@eDP-1" = {
            type = "login_box";
            output = "eDP-1";
            placement_width = 2048.0;
            placement_height = 1280.0;
            cx = 1024.0;
            cy = 960.0;
            box_width = 810.0;
            box_height = 196.0;
            rotation = 0.0;
            enabled = true;
            settings = {
              layout = "regular";
              show_session_buttons = true;
              show_media = true;
              show_media_controls = true;
              show_weather = true;
              show_unlock_hint = true;
              show_caps_lock = true;
              show_keyboard_layout = true;
              show_login_button = true;
              show_password_reveal = true;
              background_color = "surface_container";
              background_opacity = 0.90;
              background_radius = 18.0;
              input_opacity = 0.96;
              input_radius = 10.0;
            };
          };

          "lockscreen-login-box@HDMI-A-1" = {
            type = "login_box";
            output = "HDMI-A-1";
            placement_width = 3440.0;
            placement_height = 1440.0;
            cx = 1720.0;
            cy = 1080.0;
            box_width = 810.0;
            box_height = 196.0;
            rotation = 0.0;
            enabled = true;
            settings = {
              layout = "regular";
              show_session_buttons = true;
              show_media = true;
              show_media_controls = true;
              show_weather = true;
              show_unlock_hint = true;
              show_caps_lock = true;
              show_keyboard_layout = true;
              show_login_button = true;
              show_password_reveal = true;
              background_color = "surface_container";
              background_opacity = 0.90;
              background_radius = 18.0;
              input_opacity = 0.96;
              input_radius = 10.0;
            };
          };
        };
      };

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
    };
  };
}
