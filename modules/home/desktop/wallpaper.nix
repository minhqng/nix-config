{
  lib,
  osConfig,
  pkgs,
  ...
}:

# The wallpaper from the first moments of the session. Dux Shell draws the wallpaper itself,
# but only once its QML has loaded, about two seconds after niri shows the outputs; until
# then niri showed its empty backdrop. wallpaper-preload starts with Dux Shell, shows the
# same wallpaper with swaybg (a static image, ready within a fraction of a second), and
# exits once Dux Shell's own wallpaper surface is on every output, taking swaybg with it:
# swaybg sits above it (Dux places its wallpaper in the overview backdrop), so it must not
# outlive the handover.
#
# The wallpaper is read the way Dux Shell resolves it (Common/SessionData.qml): per output
# when per-monitor wallpapers are on, otherwise `wallpaperPath`; a "#RRGGBB" value is a
# plain colour, and videos are left to Dux Shell. The fill mode follows the global or
# per-output setting.
let
  preload = pkgs.writeShellApplication {
    name = "wallpaper-preload";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      osConfig.programs.niri.package
      pkgs.swaybg
    ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/dms/session.json"
      settings="''${XDG_CONFIG_HOME:-$HOME/.config}/dms/settings.json"
      if [ ! -r "$state" ]; then
        echo "No Dux Shell session state yet; nothing to show."
        exit 0
      fi
      fill=$(jq -r '.wallpaperFillMode // "Fill"' "$settings" 2>/dev/null || echo Fill)

      # Qt fill modes (Theme.getFillMode) as swaybg modes.
      swaybg_mode() {
        case "$1" in
          Stretch) echo stretch ;;
          Fit | PreserveAspectFit) echo fit ;;
          Tile*) echo tile ;;
          Pad | Center) echo center ;;
          *) echo fill ;;
        esac
      }

      # Fails the unit (rather than showing nothing) when niri cannot be reached.
      active=$(niri msg --json outputs | jq -r '.[] | select(.current_mode != null) | .name')
      args=()
      outputs=()
      while read -r output; do
        [ -n "$output" ] || continue
        wallpaper=$(jq -r --arg o "$output" '
          (if .perMonitorWallpaper then .monitorWallpapers[$o] else null end) // .wallpaperPath // empty
        ' "$state")
        mode=$(jq -r --arg o "$output" --arg fill "$fill" '
          (if .perMonitorWallpaper then (.monitorWallpaperFillModes // {})[$o] else null end) // $fill
        ' "$state")
        case "$wallpaper" in
          "") continue ;;
          "#"*) args+=(-o "$output" -c "$wallpaper") ;;
          *.mp4 | *.webm | *.mkv | *.mov | *.avi | *.m4v) continue ;;
          *)
            [ -r "$wallpaper" ] || continue
            args+=(-o "$output" -i "$wallpaper" -m "$(swaybg_mode "$mode")")
            ;;
        esac
        echo "Showing $wallpaper on $output until Dux Shell draws it."
        outputs+=("$output")
      done <<<"$active"
      if [ "''${#outputs[@]}" -eq 0 ]; then
        echo "No wallpaper to show."
        exit 0
      fi

      swaybg "''${args[@]}" &
      swaybg_pid=$!
      trap 'kill "$swaybg_pid" 2>/dev/null || true' EXIT

      # Dux Shell's wallpaper: a "quickshell" surface on the background layer of each output.
      for ((tenths = 1; tenths <= 300; tenths++)); do
        if niri msg --json layers | jq -e --args '
          [.[] | select(.namespace == "quickshell" and .layer == "Background") | .output] as $drawn
          | $ARGS.positional - $drawn == []
        ' "''${outputs[@]}" >/dev/null; then
          # It decodes the image after its surface appears.
          sleep 1.5
          echo "Dux Shell drew its wallpaper after $((tenths / 10)).$((tenths % 10)) s; handing over."
          exit 0
        fi
        sleep 0.1
      done
      echo "Dux Shell did not draw its wallpaper within 30 s; stopping."
    '';
  };
in
{
  home.packages = [ preload ];

  systemd.user.services.wallpaper-preload = {
    Unit = {
      Description = "Wallpaper until Dux Shell draws its own";
      PartOf = [ "graphical-session.target" ];
      # Like Dux Shell: after niri is up and has published NIRI_SOCKET.
      After = [ "graphical-session.target" ];
      Requisite = [ "graphical-session.target" ];
    };
    Service = {
      Type = "exec";
      ExecStart = lib.getExe preload;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
