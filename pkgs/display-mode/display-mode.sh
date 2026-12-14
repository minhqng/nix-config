# shellcheck shell=bash
# display-mode: presentation and multi-monitor modes for niri (Win+P equivalent).
#
#   mirror      laptop panel duplicated full-screen on the external display
#   extend      independent desktops on both displays (niri's default on hotplug)
#   external    external display only (laptop panel off)
#   internal    laptop panel only (external display off)
#   menu        pick one of the above in the Dux launcher
#   status      print the current mode and outputs
#
# Options: --output NAME  external output to use (default: the only/first external one)
#
# niri has no compositor-side mirroring. `mirror` keeps both outputs at their native mode
# and shows the laptop panel on the external output with wl-mirror (screencopy, scaled to
# fit with the aspect ratio preserved). The external output is moved away from the panel so
# the pointer cannot wander onto it; `extend` restores its previous position.
#
# Output changes made here are transient (niri IPC) and never touch the config files that
# Dux Shell's Displays page manages. Because they outlive a hot-unplug, `mirror` and
# `external` start a guard that returns to the laptop panel when the external display
# disappears; otherwise unplugging a projector could leave the panel dark.
#
# While mirroring, Dux Shell's Do Not Disturb is held so that notification popups on the
# panel do not reach the audience (see hold_dnd).

set -euo pipefail

readonly unit="display-mode-mirror"
readonly guard_unit="display-mode-guard"
readonly state_dir="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/display-mode"
readonly saved="$state_dir/position.json"
readonly dnd_held="$state_dir/dnd-held"
self=$(readlink -f "$0")
readonly self
# Distance between the panel and a mirroring external output: far enough that the outputs
# are not adjacent (the pointer only crosses between directly adjacent outputs).
readonly mirror_gap=4096
readonly panel_pattern='^(eDP|LVDS|DSI)-'

external=""

usage() {
  cat <<'EOF'
Usage: display-mode [--output NAME] [mirror|extend|external|internal|status|menu]

  mirror     show the laptop panel on the external display (both at native resolution)
  extend     separate desktops on both displays
  external   external display only (laptop panel off)
  internal   laptop panel only (external displays off)
  status     print the current mode and outputs
  menu       choose a mode in the Dux launcher (default)
EOF
}

die() {
  notify "Display mode" "$1" critical
  echo "display-mode: $1" >&2
  exit 1
}

notify() {
  local urgency=${3:-normal}
  notify-send --app-name="Display mode" --icon=video-display --urgency="$urgency" \
    --hint=string:x-dunst-stack-tag:display-mode "$1" "$2" 2>/dev/null || true
}

outputs() {
  niri msg --json outputs
}

internal_output() {
  outputs | jq -r --arg p "$panel_pattern" 'keys[] | select(test($p))' | head -n1
}

external_outputs() {
  outputs | jq -r --arg p "$panel_pattern" 'keys[] | select(test($p) | not)' | LC_ALL=C sort
}

connected() {
  outputs | jq -e --arg o "$1" 'has($o)' >/dev/null
}

resolve_external() {
  if [[ -n $external ]]; then
    connected "$external" || die "Output $external is not connected."
    return
  fi
  external=$(external_outputs | head -n1)
  [[ -n $external ]] || die "No external display is connected."
}

unit_active() {
  systemctl --user --quiet is-active "$1.service"
}

stop_unit() {
  if unit_active "$1"; then
    systemctl --user stop "$1.service"
  fi
  systemctl --user reset-failed "$1.service" 2>/dev/null || true
}

save_position() {
  mkdir -p "$state_dir"
  [[ -e $saved ]] && return 0
  outputs | jq --arg o "$external" '{output: $o, logical: .[$o].logical}' >"$saved"
}

restore_position() {
  if [[ -e $saved ]] && jq -e --arg o "$external" '.output == $o and .logical != null' "$saved" >/dev/null; then
    niri msg output "$external" position set \
      "$(jq -r '.logical.x' "$saved")" "$(jq -r '.logical.y' "$saved")"
  else
    niri msg output "$external" position auto
  fi
  rm -f "$saved"
}

start_guard() {
  stop_unit "$guard_unit"
  systemd-run --user --quiet --collect --unit="$guard_unit" \
    --description="Restore the laptop panel when $external is unplugged" \
    -- "$self" --output "$external" watch
}

# Notification popups are drawn on the panel that wl-mirror copies. niri renders
# screencopy frames as screen captures, which the popups' `block-out-from "screencast"`
# rule does not cover, and it reports only screencopy with damage tracking (not
# wl-mirror's) as a screencast, so Dux's "Do Not Disturb while screen sharing" does not
# see the mirror either. The mirror unit therefore holds Do Not Disturb from start to stop.
# Do Not Disturb turned on indefinitely belongs to the user and is left alone; a timed one
# is replaced so that it cannot run out mid-talk. Failures never block the mirror.
hold_dnd() {
  local on timed_until
  on=$(dms ipc call notifications getDoNotDisturb 2>/dev/null) || return 0
  timed_until=$(dms ipc call notifications getDoNotDisturbUntil 2>/dev/null) || return 0
  if [[ $on == true && $timed_until == 0 ]]; then
    return 0
  fi
  dms ipc call notifications enableDoNotDisturbIndefinitely >/dev/null 2>&1 || return 0
  mkdir -p "$state_dir"
  : >"$dnd_held"
}

release_dnd() {
  [[ -e $dnd_held ]] || return 0
  rm -f "$dnd_held"
  dms ipc call notifications disableDoNotDisturb >/dev/null 2>&1 || true
}

cmd_mirror() {
  local internal
  internal=$(internal_output)
  [[ -n $internal ]] || die "The laptop panel is not available (lid closed?)."
  resolve_external

  niri msg output "$internal" on
  niri msg output "$external" on
  save_position

  local x y
  read -r x y < <(outputs | jq -r --arg i "$internal" --argjson gap "$mirror_gap" \
    '.[$i].logical | "\(.x + .width + $gap) \(.y)"')
  niri msg output "$external" position set "$x" "$y"

  stop_unit "$unit"
  # Ordered after Dux Shell so that at logout the mirror stops first and the release
  # still reaches the shell (Do Not Disturb is saved with the session).
  systemd-run --user --quiet --collect --unit="$unit" \
    --description="Mirror $internal on $external" \
    --property=After=dms.service \
    --property="ExecStartPre=$self hold-dnd" \
    --property="ExecStopPost=$self release-dnd" \
    -- "$(command -v wl-mirror)" --fullscreen-output "$external" "$internal"
  start_guard

  notify "Mirroring displays" "$internal is shown on $external at its native resolution."
}

cmd_extend() {
  local internal
  internal=$(internal_output)
  resolve_external
  stop_unit "$guard_unit"
  stop_unit "$unit"
  [[ -n $internal ]] && niri msg output "$internal" on
  niri msg output "$external" on
  restore_position
  notify "Extended desktop" "$external is a separate workspace area."
}

cmd_external() {
  local internal
  internal=$(internal_output)
  resolve_external
  stop_unit "$unit"
  niri msg output "$external" on
  restore_position
  [[ -n $internal ]] && niri msg output "$internal" off
  start_guard
  notify "External display only" "The laptop panel is off."
}

cmd_internal() {
  local internal
  internal=$(internal_output)
  [[ -n $internal ]] || die "The laptop panel is not available (lid closed?)."
  stop_unit "$guard_unit"
  stop_unit "$unit"
  niri msg output "$internal" on
  external=$(external_outputs | head -n1)
  if [[ -n $external ]]; then
    restore_position
    local name
    while read -r name; do
      niri msg output "$name" off
    done < <(external_outputs)
  fi
  notify "Laptop panel only" "External displays are off."
}

# Run by display-mode-guard.service while mirroring or using the external display only.
cmd_watch() {
  [[ -n $external ]] || die "watch needs --output."
  local internal
  internal=$(internal_output)
  while sleep 2; do
    # The compositor went away (session ended): nothing left to restore.
    outputs >/dev/null 2>&1 || exit 0
    connected "$external" && continue

    stop_unit "$unit"
    [[ -n $internal ]] && niri msg output "$internal" on
    # Applied by niri when the display is connected again (it keeps transient settings).
    niri msg output "$external" position auto >/dev/null
    rm -f "$saved"
    notify "Display disconnected" "$external was unplugged; the laptop panel is on."
    exit 0
  done
}

cmd_status() {
  local mode="extend"
  if unit_active "$unit"; then
    mode="mirror"
  elif unit_active "$guard_unit"; then
    mode="external"
  fi
  echo "mode: $mode"
  outputs | jq -r 'to_entries[] | "\(.key): " +
    (if .value.logical == null then "off"
     else "\(.value.modes[.value.current_mode].width)x\(.value.modes[.value.current_mode].height)" +
          " scale \(.value.logical.scale) at \(.value.logical.x),\(.value.logical.y)"
     end)'
}

cmd_menu() {
  # One menu at a time: a single press of the display key can arrive as XF86Display and as
  # Super+P (different input devices report it), and both are bound.
  mkdir -p "$state_dir"
  exec 9>"$state_dir/menu.lock"
  flock --nonblock 9 || exit 0
  if [[ -z $(external_outputs) ]]; then
    # Leftovers of a mode whose display is gone: return to the panel.
    if unit_active "$unit" || unit_active "$guard_unit"; then
      cmd_internal
    else
      notify "Display mode" "No external display is connected."
    fi
    exit 0
  fi
  local choice
  choice=$(printf '%s\n' "Mirror" "Extend" "External display only" "Laptop panel only" |
    dms dmenu --prompt "Display mode" --no-custom --icon desktop_windows) || exit 0
  case $choice in
    "Mirror") cmd_mirror ;;
    "Extend") cmd_extend ;;
    "External display only") cmd_external ;;
    "Laptop panel only") cmd_internal ;;
    *) exit 0 ;;
  esac
}

main() {
  local cmd=""
  while (($#)); do
    case $1 in
      --output)
        external=${2:?--output needs a name}
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        cmd=$1
        shift
        ;;
    esac
  done

  case ${cmd:-menu} in
    mirror) cmd_mirror ;;
    extend) cmd_extend ;;
    external) cmd_external ;;
    internal) cmd_internal ;;
    status) cmd_status ;;
    menu) cmd_menu ;;
    # Internal: run by display-mode-guard.service and display-mode-mirror.service.
    watch) cmd_watch ;;
    hold-dnd) hold_dnd ;;
    release-dnd) release_dnd ;;
    *) die "Unknown mode '$cmd' (mirror, extend, external, internal, status, menu)." ;;
  esac
}

main "$@"
