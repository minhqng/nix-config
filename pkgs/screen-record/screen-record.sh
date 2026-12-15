# screen-record: screen recording through the ScreenCast portal (Super+Alt+V).
#
# The recording is a portal screencast, so niri reports it as a cast like a meeting's share:
# Dux turns Do Not Disturb on and shows the screen-share indicator on the bar, and niri
# blanks notification popups and the other panels its "screencast" rules name (niri.kdl).
# gpu-screen-recorder encodes H.264 on the GPU (VA-API); no daemon, no capabilities.
#
#   toggle   start, or stop and save the running recording
#   start    record; the portal dialog asks for a source unless one was remembered
#   stop     stop and save
#   pick     forget the remembered source and start, so the dialog asks again
#   finished (the unit's stop hook) report the saved file, or a failure
set -euo pipefail

# A fixed unit name gives one recording at a time. The portal derives no app ID for it (it
# does only for "app-*" units with a desktop file), so the remembered source is stored for
# the empty app ID; gpu-screen-recorder keeps the matching token in $token.
readonly unit=screen-record
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/screen-record"
readonly state_dir
readonly token="$state_dir/portal-token" current="$state_dir/current-file"
self=$(readlink -f "$0")
readonly self

state() { systemctl --user show --property=ActiveState --value "$unit.service" 2>/dev/null; }

cmd_start() {
  case $(state) in active | activating | deactivating) return 0 ;; esac
  local dir file
  dir="$(xdg-user-dir VIDEOS)/Screencasts"
  mkdir -p "$dir"
  file="$dir/Screencast from $(date '+%Y-%m-%d %H-%M-%S').mp4"
  printf '%s\n' "$file" >"$current" # before the unit, whose stop hook removes it
  systemctl --user reset-failed "$unit.service" 2>/dev/null || true
  # SIGINT is gpu-screen-recorder's "stop and save"; logging out saves too (PartOf). Exit 60
  # means the portal dialog was cancelled. AAC rather than the default Opus, because chat
  # apps and Safari play H.264 + AAC in MP4 everywhere. If the GPU cannot encode (a driver
  # regression), recording falls back to the CPU instead of failing.
  systemd-run --user --quiet --collect --unit="$unit" \
    --description="Screen recording" \
    --property=PartOf=graphical-session.target \
    --property=KillSignal=SIGINT \
    --property=SuccessExitStatus=60 \
    --setenv=SCREEN_RECORD_FILE="$file" \
    --property="ExecStopPost=-$self finished" \
    -- gpu-screen-recorder -w portal \
    -restore-portal-session yes -portal-session-token-filepath "$token" \
    -a "default_output|default_input" -ac aac \
    -fallback-cpu-encoding yes -v no -o "$file" || {
    rm -f "$current"
    return 1
  }
}

cmd_stop() {
  case $(state) in active | activating) ;; *) return 0 ;; esac
  # While the portal dialog is open, gpu-screen-recorder waits for its answer without
  # looking at its stop flag, and it opens the output file only after a source is chosen.
  # So with no file yet there is nothing to save: end it at once rather than after systemd's
  # stop timeout. The portal closes the dialog when its client goes away.
  if [[ ! -e $(cat "$current" 2>/dev/null) ]]; then
    systemctl --user kill --signal=SIGKILL "$unit.service" 2>/dev/null || true
  fi
  systemctl --user stop "$unit.service" 2>/dev/null || true
}

cmd_toggle() {
  case $(state) in
  active | activating) cmd_stop ;;
  deactivating) ;; # still saving
  *) cmd_start ;;
  esac
}

cmd_pick() {
  cmd_stop
  rm -f "$token"
  cmd_start
}

cmd_finished() { # ExecStopPost; systemd sets SERVICE_RESULT and EXIT_STATUS
  local file=${SCREEN_RECORD_FILE:?}
  rm -f "$current"
  if [[ -s $file ]]; then
    # Dux keeps Do Not Disturb for a few seconds after a cast, so this goes quietly to the
    # notification centre, with Open and Open Folder actions.
    dms notify -a "Screen recording" -i media-record \
      "Screen recording saved" "${file##*/}" --file "$file" || true
    return 0
  fi
  rm -f "$file"
  # Cancelled in the dialog (exit 60, a success here) or stopped before choosing: no news.
  [[ ${SERVICE_RESULT:-} == success || ${EXIT_STATUS:-} == KILL ]] && return 0
  dms notify -u critical -a "Screen recording" -i media-record \
    "Screen recording failed" "Nothing was saved. Details: journalctl --user -u $unit" || true
}

# One command at a time (two quick presses), except the stop hook, which runs inside a stop.
if [[ ${1:-toggle} != finished ]]; then
  mkdir -p "$state_dir"
  exec 9>"$state_dir/lock"
  flock 9
fi

case ${1:-toggle} in
toggle) cmd_toggle ;;
start) cmd_start ;;
stop) cmd_stop ;;
pick) cmd_pick ;;
finished) cmd_finished ;;
*)
  echo "usage: screen-record [toggle|start|stop|pick]" >&2
  exit 2
  ;;
esac
