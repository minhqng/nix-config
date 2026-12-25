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
# The Do Not Disturb the mirror holds: "<deadline> <deadline to restore, or 0>" (epoch ms).
# Persistent, unlike the rest: Dux saves Do Not Disturb with the session, so a lease left
# by a session that ended while mirroring is settled at the next start (see settle_lease).
readonly dnd_lease="${XDG_STATE_HOME:-$HOME/.local/state}/display-mode/dnd-lease"
# Held as a short lease, renewed while mirroring, so that it ends by itself if the session
# ends first.
readonly lease_ms=$((5 * 60 * 1000)) renew_ms=$((3 * 60 * 1000))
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
    "$1" "$2" 2>/dev/null || true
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

# The same from the kernel, which names connectors as niri does: read by the shell itself, for
# the guard, which asks every two seconds for hours.
plugged_in() {
  local file state
  for file in /sys/class/drm/card*-"$1"/status; do
    read -r state 2>/dev/null <"$file" && [[ $state == connected ]] && return 0
  done
  return 1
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

stop_unit() { # whatever its state, including between restarts
  systemctl --user stop "$1.service" 2>/dev/null || true
  systemctl --user reset-failed "$1.service" 2>/dev/null || true
}

# Stopping the mirror for good settles its Do Not Disturb lease. Its stop hook does not
# when wl-mirror failed (a restart takes the lease over), and no hook runs at all when the
# mirror is stopped between restarts.
stop_mirror() {
  stop_unit "$unit"
  with_dnd_lock settle_lease
}

# Ends the current mode: the guard first, never in the middle of a lease renewal (an
# interrupted one would leave Do Not Disturb on until its deadline), then the mirror.
stop_modes() {
  with_dnd_lock stop_unit "$guard_unit"
  stop_unit "$guard_unit" # in case the lock was not free in time
  stop_mirror
}

save_position() {
  mkdir -p "$state_dir"
  [[ -e $saved ]] && return 0
  outputs | jq --arg o "$external" '{output: $o, logical: .[$o].logical}' >"$saved"
}

# Puts back a display that a mirror moved. One that no mirror moved keeps its place: "auto"
# would drop the position the user configured, and once the panel is on again niri would
# place the display after it. The saved place lives in the runtime directory, exactly as
# long as niri's own changes to the layout.
restore_position() {
  [[ -e $saved ]] || return 0
  if jq -e --arg o "$external" '.output == $o and .logical != null' "$saved" >/dev/null; then
    niri msg output "$external" position set \
      "$(jq -r '.logical.x' "$saved")" "$(jq -r '.logical.y' "$saved")"
  elif jq -e --arg o "$external" '.output == $o' "$saved" >/dev/null; then
    niri msg output "$external" position auto # moved, but its place was not known
  fi
  rm -f "$saved"
}

start_guard() { # mode it guards: mirror or external
  stop_unit "$guard_unit"
  systemd-run --user --quiet --collect --unit="$guard_unit" \
    --description="Restore the laptop panel when $external is unplugged" \
    --property=PartOf=graphical-session.target \
    -- "$self" --output "$external" watch "$1"
}

# Notification popups are drawn on the panel that wl-mirror copies. niri renders
# screencopy frames as screen captures, which the popups' `block-out-from "screencast"`
# rule does not cover, and it reports only screencopy with damage tracking (not
# wl-mirror's) as a screencast, so Dux's "Do Not Disturb while screen sharing" does not
# see the mirror either. The mirror therefore holds Do Not Disturb itself, as a timed one
# (a lease) that the guard renews and that ends through Dux's own timer:
#   - Do Not Disturb turned on indefinitely by the user is left alone;
#   - Dux's own screen-share hold is taken over, because Dux drops it when the share ends,
#     possibly mid-talk;
#   - a timed one is extended while mirroring and restored afterwards;
#   - anything the user changes while mirroring is theirs: the lease is dropped;
#   - after a logout or crash while mirroring, the lease runs out within minutes, and the
#     next session start restores the user's own deadline.
# The hooks run in separate processes (the mirror unit's ExecStartPre/ExecStopPost, the
# guard, the session-start unit) and serialise on a lock. Failures never block the mirror.
dux_dnd() {
  timeout 5 dms ipc call notifications "$@" 2>/dev/null
}

# Dux's IPC exits 0 even for an unknown function, so replies are checked: no valid reply
# means the shell is not answering (still starting, or restarting).
dnd_until() {
  local reply
  reply=$(dux_dnd getDoNotDisturbUntil) && [[ $reply =~ ^[0-9]+$ ]] && echo "$reply"
}

dnd_on() {
  local reply
  reply=$(dux_dnd getDoNotDisturb) && [[ $reply =~ ^(true|false)$ ]] && echo "$reply"
}

now_ms() {
  date +%s%3N
}

with_dnd_lock() {
  mkdir -p "$state_dir"
  (
    flock --wait 10 7 || exit 0
    "$@"
  ) 7>"$state_dir/dnd.lock"
}

# Prints the lease ("deadline restore"); fails if there is none. Never fails the caller:
# the guard runs renew_dnd under `set -e`.
read_lease() {
  local lease
  lease=$(cat "$dnd_lease" 2>/dev/null) || return 1
  [[ $lease =~ ^[0-9]+\ [0-9]+$ ]] && echo "$lease"
}

take_lease() { # deadline, deadline to restore
  [[ $(dux_dnd enableDoNotDisturbUntil "$1") == *SUCCESS ]] || return 0
  mkdir -p "${dnd_lease%/*}"
  echo "$1 $2" >"$dnd_lease"
}

# Hands a lease back to Dux's timer, which ends it now or at the user's own deadline. An
# expiry is not the user dismissing Do Not Disturb, so Dux holds it again if a screen
# share is still running. Kept while Dux does not answer, to be settled later.
settle_lease() {
  local deadline restore until end
  read -r deadline restore < <(read_lease) || return 0
  until=$(dnd_until) || return 0
  if [[ $until == "$deadline" ]]; then
    end=$(($(now_ms) + 2000))
    ((restore > end)) && end=$restore
    [[ $(dux_dnd enableDoNotDisturbUntil "$end") == *SUCCESS ]] || return 0
  fi
  rm -f "$dnd_lease"
}

hold_dnd() {
  settle_lease # left by a session that ended while mirroring
  local on until now restore=0
  on=$(dnd_on) && until=$(dnd_until) || return 0
  now=$(now_ms)
  if [[ $on == true && $until == 0 ]]; then
    [[ $(timeout 5 dms ipc call settings dumpSession 2>/dev/null |
      jq -r '.doNotDisturbHeldByScreenShare // false' 2>/dev/null) == true ]] || return 0
  elif [[ $on == true ]]; then
    restore=$until
  fi
  take_lease "$((restore > now + lease_ms ? restore : now + lease_ms))" "$restore"
}

# Run by the guard's loop while mirroring.
renew_dnd() {
  local deadline restore now until on
  read -r deadline restore < <(read_lease) || return 0
  now=$(now_ms)
  ((now >= deadline - renew_ms)) || return 0
  until=$(dnd_until) && on=$(dnd_on) || return 0 # Dux restarting: next round
  # Still ours, or it ran out while Dux was not answering (Dux ends an expired Do Not
  # Disturb when it starts); anything else is the user's choice.
  if [[ $until == "$deadline" ]] || { [[ $until == 0 && $on == false ]] && ((now >= deadline)); }; then
    take_lease "$((now + lease_ms))" "$restore"
  else
    rm -f "$dnd_lease"
  fi
}

# The mirror unit's stop hook. A wl-mirror that failed keeps the lease: systemd may
# restart it, and the restart's hold takes the lease over without a gap. Whatever stops the
# mirror for good settles it (stop_mirror).
cmd_release() {
  [[ ${SERVICE_RESULT:-success} == success ]] || return 0
  with_dnd_lock settle_lease
}

# Run once at session start (display-mode-settle.service, only if a lease was left).
cmd_settle() {
  local i
  for ((i = 0; i < 30; i++)); do
    dnd_until >/dev/null && break
    sleep 2
  done
  with_dnd_lock settle_unless_mirroring
}

# Checked under the lock: a mirror started meanwhile (its hold waits for the lock) owns
# the lease now.
settle_unless_mirroring() {
  mirror_running || settle_lease
}

# Serialises display changes: the mode commands with each other and with the guard's
# restore, so that two of them never interleave their output changes.
lock_modes() {
  mkdir -p "$state_dir"
  exec 8>"$state_dir/mode.lock"
  flock --wait 30 8 || die "Another display change did not finish."
}

cmd_mirror() {
  lock_modes
  local internal
  internal=$(internal_output)
  [[ -n $internal ]] || die "The laptop panel is not available (lid closed?)."
  resolve_external

  stop_modes
  niri msg output "$internal" on
  niri msg output "$external" on
  save_position

  local x y
  read -r x y < <(outputs | jq -r --arg i "$internal" --argjson gap "$mirror_gap" \
    '.[$i].logical | "\(.x + .width + $gap) \(.y)"')
  # From here a failure would leave the external display parked out of reach with nothing
  # on it, so it is undone. wl-mirror exits 1 when an output disappears or the capture
  # fails; systemd restarts it twice at most within 30 s, then the guard falls back to
  # Extend.
  # No "mirroring" notification: Do Not Disturb would hold it back, and both screens show
  # the result anyway.
  if ! niri msg output "$external" position set "$x" "$y" ||
    ! systemd-run --user --quiet --collect --unit="$unit" \
      --description="Mirror $internal on $external" \
      --property=Restart=on-failure --property=RestartSec=1 \
      --property=StartLimitIntervalSec=30 --property=StartLimitBurst=3 \
      --property="ExecStartPre=-$self hold-dnd" \
      --property="ExecStopPost=-$self release-dnd" \
      -- "$(command -v wl-mirror)" --fullscreen-output "$external" "$internal" ||
    ! start_guard mirror; then
    stop_modes
    restore_position
    die "Mirroring did not start; $external is a separate desktop area."
  fi
}

cmd_extend() {
  lock_modes
  local internal
  internal=$(internal_output)
  resolve_external
  stop_modes
  [[ -n $internal ]] && niri msg output "$internal" on
  niri msg output "$external" on
  restore_position
  notify "Extended desktop" "$external is a separate workspace area."
}

cmd_external() {
  lock_modes
  local internal
  internal=$(internal_output)
  resolve_external
  stop_modes
  niri msg output "$external" on
  restore_position
  # The guard first: once the panel is off, it is what brings it back.
  start_guard external
  [[ -n $internal ]] && niri msg output "$internal" off
  notify "External display only" "The laptop panel is off."
}

cmd_internal() {
  lock_modes
  local internal
  internal=$(internal_output)
  [[ -n $internal ]] || die "The laptop panel is not available (lid closed?)."
  stop_modes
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

mirror_running() { # also while systemd restarts it: stop hook, then the restart delay
  [[ $(systemctl --user show -P ActiveState "$unit.service") =~ ^(active|activating|deactivating|reloading)$ ]]
}

# Run by display-mode-guard.service while mirroring or using the external display only.
cmd_watch() { # mode: mirror or external
  local mode=${1:?watch needs a mode}
  [[ -n $external ]] || die "watch needs --output."
  local internal
  internal=$(internal_output)
  while sleep 2; do
    if ! plugged_in "$external"; then
      # The compositor went away (session ended): nothing left to restore.
      outputs >/dev/null 2>&1 || exit 0
      lock_modes
      stop_mirror
      [[ -n $internal ]] && niri msg output "$internal" on
      # Applied by niri when the display is connected again (it keeps transient settings).
      niri msg output "$external" position auto >/dev/null
      rm -f "$saved"
      notify "Display disconnected" "$external was unplugged; the laptop panel is on."
      exit 0
    fi
    [[ $mode == mirror ]] || continue
    with_dnd_lock renew_dnd
    mirror_running && continue
    lock_modes
    stop_mirror
    restore_position
    notify "Mirroring stopped" \
      "wl-mirror exited; $external is a separate desktop area. Choose Mirror to try again." \
      critical
    exit 0
  done
}

cmd_status() {
  local mode="extend"
  if unit_active "$unit"; then
    mode="mirror"
  elif unit_active "$guard_unit"; then
    mode="external"
  elif outputs | jq -e --arg p "$panel_pattern" \
    '[to_entries[] | select(.key | test($p) | not)] | all(.value.logical == null)' \
    >/dev/null; then
    mode="internal"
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
  local args=()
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
        args+=("$1")
        shift
        ;;
    esac
  done
  local cmd=${args[0]:-menu}

  case $cmd in
    mirror) cmd_mirror ;;
    extend) cmd_extend ;;
    external) cmd_external ;;
    internal) cmd_internal ;;
    status) cmd_status ;;
    menu) cmd_menu ;;
    # Internal: run by display-mode-guard.service, display-mode-mirror.service and
    # display-mode-settle.service. (renew-dnd is one round of the guard, for the VM test.)
    watch) cmd_watch "${args[1]:-}" ;;
    hold-dnd) with_dnd_lock hold_dnd ;;
    renew-dnd) with_dnd_lock renew_dnd ;;
    release-dnd) cmd_release ;;
    settle) cmd_settle ;;
    *) die "Unknown mode '$cmd' (mirror, extend, external, internal, status, menu)." ;;
  esac
}

main "$@"
