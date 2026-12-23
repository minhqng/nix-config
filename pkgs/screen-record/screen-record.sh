# screen-record: screen recording (Super+Alt+V, and the toolbar of the capture key).
#
# Two ways in, one unit, so one recording at a time:
#
# - Through the ScreenCast portal (toggle, start, pick), like a meeting's share: its dialog
#   offers a monitor, a single window, or niri's Dynamic Cast Target. niri blanks notification
#   popups and the other panels its "screencast" rules name (niri.kdl). gpu-screen-recorder.
# - Directly (region, screen), without a dialog: an area drawn on the screen, or the monitor
#   in use. The portal has no areas, and gpu-screen-recorder records them only with a
#   cap_sys_admin helper; wl-screenrec does it through screencopy, like a screenshot. niri
#   reports that as a cast too, so Do Not Disturb keeps popups out, and password prompts are
#   blanked in every capture; a clipboard history or notification centre opened inside the
#   area would show.
#
# Both encode H.264 on the GPU (VA-API) and record the speakers and the microphone in one
# track; Dux turns Do Not Disturb on and shows the screen-share indicator. Both write the file
# in pieces while they record, so one that ends halfway (a crash, signing out, an empty
# battery) still plays. No daemon, no capabilities.
#
#   toggle   start through the portal, or stop and save the running recording
#   start    record through the portal; its dialog asks unless a source was remembered
#   pick     forget the remembered source and start, so the dialog asks again
#   region   record an area (drag it, or click a window)
#   screen   record the monitor in use
#   stop     stop and save
#   direct   (the unit's process for region and screen) run the recorder
#   finished (the unit's stop hook) report a failure, or the saved file through
#   announce (a unit of its own), once Do Not Disturb is over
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

running() { case $(state) in active | activating | deactivating) ;; *) false ;; esac; }

# record COMMAND...: run COMMAND in the unit, with the new file's path after it. It gets
# SIGINT to stop and save, alone (KillMode), also when the session ends (PartOf).
record() {
  local dir file
  dir="$(xdg-user-dir VIDEOS)/Screencasts"
  mkdir -p "$dir"
  file="$dir/Screencast from $(date '+%Y-%m-%d %H-%M-%S').mp4"
  printf '%s\n' "$file" >"$current" # before the unit, whose stop hook removes it
  systemctl --user reset-failed "$unit.service" 2>/dev/null || true
  systemd-run --user --quiet --collect --unit="$unit" \
    --description="Screen recording" \
    --property=PartOf=graphical-session.target \
    --property=KillSignal=SIGINT \
    --property=KillMode=mixed \
    --property=SuccessExitStatus=60 \
    --setenv=SCREEN_RECORD_FILE="$file" \
    --property="ExecStopPost=-$self finished" \
    -- "$@" "$file" || {
    rm -f "$current"
    return 1
  }
}

# AAC rather than the default Opus, because chat apps and Safari play H.264 + AAC in MP4
# everywhere. If the GPU cannot encode (a driver regression), recording falls back to the CPU
# instead of failing. Exit 60 (SuccessExitStatus) means the dialog was cancelled.
cmd_start() {
  running && return 0
  record gpu-screen-recorder -w portal \
    -restore-portal-session yes -portal-session-token-filepath "$token" \
    -a "default_output|default_input" -ac aac \
    -fallback-cpu-encoding yes -v no -o
}

cmd_region() {
  local area
  area=$(dms screenshot region --no-confirm --geometry) || return 0 # cancelled
  one_at_a_time
  running && return 0
  record "$self" direct --geometry "$area"
}

cmd_screen() {
  running && return 0
  record "$self" direct --output "$(niri msg --json focused-output | jq -r .name)"
}

cmd_direct() { # --geometry AREA or --output MONITOR, then the file
  local file=${*: -1} encoder recorder='' writer status stopped=''
  local -a source=("${@:1:$#-1}")
  trap 'stopped=1; [[ -z $recorder ]] || kill -INT "$recorder" 2>/dev/null || true' INT
  : >"$file" # a stop from now on is one that saves (cmd_stop)
  for encoder in gpu cpu; do # on the CPU if the GPU cannot encode (a driver regression)
    exec 3> >(write_file "$file")
    writer=$!
    "record_on_$encoder" "${source[@]}" &
    recorder=$!
    exec 3>&- # the recorder alone holds it now, so the file ends when the recorder does
    first_frame "$recorder" &
    add_microphone "$recorder" || echo "The microphone is not recorded." >&2
    status=0
    wait_for "$recorder" || status=$?
    wait_for "$writer" || true
    [[ $stopped ]] && return 0
    [[ -s $file ]] && return "$status"
  done
  return 1
}

wait_for() { # PID; the stop signal interrupts `wait`, but not this
  local status=0
  while kill -0 "$1" 2>/dev/null; do wait "$1" && status=0 || status=$?; done
  return "$status"
}

# The recorder's stream, which the GPU has encoded already, as an MP4 written in pieces of a
# second; at the end ffmpeg turns it into an ordinary one, for apps that take no pieces.
# (gpu-screen-recorder does the same itself.)
write_file() {
  exec ffmpeg -nostdin -loglevel warning -analyzeduration 1000000 -f nut -i pipe:0 -c copy \
    -movflags hybrid_fragmented -frag_duration 1000000 -flush_packets 1 -y "$1"
}

# Both only take a frame when something changes, which saves power and is how niri tells a
# recording from a screenshot. So a still screen, a slide for example, would have no picture
# until it changes, and wf-recorder waits for a change to stop. The toolbar's plugin makes one
# that nobody sees (CaptureToolbar.qml), at the start and at the end.
refresh() { dms ipc call capture refresh >/dev/null 2>&1 || true; }

first_frame() { # once niri reports the recorder PID as a cast
  for _ in {1..60}; do
    kill -0 "$1" 2>/dev/null || return 0
    if niri msg --json casts | jq -e --argjson pid "$1" 'any(.[]; .pid == $pid)' >/dev/null; then
      break
    fi
    sleep 0.05
  done
  refresh
}

# Both send their stream to descriptor 3, and tag the colours. Without that, players take HD
# video for BT.709, and what the GPU converted as BT.601 shows pure red as orange.
record_on_gpu() {
  exec wl-screenrec "$@" --filename pipe:3 --ffmpeg-muxer nut --max-fps 60 --codec avc \
    --ffmpeg-encoder-options \
    "colorspace=smpte170m,color_primaries=bt709,color_trc=iec61966-2-1,color_range=tv" \
    --audio --audio-device @DEFAULT_MONITOR@ --audio-codec aac
}

record_on_cpu() {
  exec wf-recorder "$@" --file pipe:3 --muxer nut --no-dmabuf --codec libx264 \
    --codec-param preset=veryfast --codec-param crf=20 \
    --filter "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
    --codec-param colorspace=bt709 --codec-param color_primaries=bt709 \
    --codec-param color_trc=iec61966-2-1 --codec-param color_range=tv \
    --audio=@DEFAULT_MONITOR@ --audio-codec aac
}

# Both record one device: the speakers' monitor. PipeWire mixes whatever is linked
# to a stream, so the microphone's ports are linked to the same stream, by hand, once it
# exists. It keeps its mute state.
add_microphone() {
  local links from to
  for _ in {1..60}; do
    kill -0 "$1" 2>/dev/null || return 1
    links=$(pw-dump | jq -r --arg pid "$1" '
      def props: .info.props // {};
      def ports($node; $way): [.[] | select((.type | endswith(":Port")) and .info.direction == $way
        and props["node.id"] == $node) | .id] | sort;
      ([.[] | select(.type | endswith(":Metadata")) | .metadata[]?
        | select(.key == "default.audio.source") | .value.name] | first) as $name
      | ([.[] | select(props["node.name"] == $name
        and (props["media.class"] // "" | startswith("Audio/Source"))) | .id] | first) as $microphone
      | ([.[] | select(props["media.class"] == "Stream/Input/Audio"
        and (props["application.process.id"] | tostring) == $pid) | .id] | first) as $stream
      | if $microphone == null and $stream != null then "none"
        else ports($microphone; "output") as $from | ports($stream; "input") as $to
          | select(($from | length) > 0) | range($to | length)
          | "\($from[. % ($from | length)]) \($to[.])" end')
    [[ $links == none ]] && return 1
    if [[ -n $links ]]; then
      while read -r from to; do pw-link "$from" "$to"; done <<<"$links"
      return 0
    fi
    sleep 0.05
  done
  return 1
}

cmd_stop() {
  case $(state) in active | activating) ;; *) return 0 ;; esac
  # While the portal dialog is open, gpu-screen-recorder waits for its answer without
  # looking at its stop flag, and it opens the output file only after a source is chosen.
  # So with no file yet there is nothing to save: end it at once rather than after systemd's
  # stop timeout. The portal closes the dialog when its client goes away.
  if [[ ! -e $(cat "$current" 2>/dev/null) ]]; then
    systemctl --user kill --signal=SIGKILL "$unit.service" 2>/dev/null || true
  else
    refresh
    { sleep 0.3 && refresh; } &
    sleep 0.15
  fi
  systemctl --user stop "$unit.service" 2>/dev/null || true
}

cmd_toggle() {
  case $(state) in
  active | activating)
    cmd_stop
    sleep 1 # and take no press, so that one too many does not start the next recording
    ;;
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
    # In a unit of its own: this one has to end before the next recording can start.
    systemd-run --user --quiet --collect -- "$self" announce "$file" "${SERVICE_RESULT:-}"
    return 0
  fi
  rm -f "$file"
  # Cancelled in the dialog (exit 60, a success here) or stopped before choosing: no news.
  [[ ${SERVICE_RESULT:-} == success || ${EXIT_STATUS:-} == KILL ]] && return 0
  dms notify -u critical -a "Screen recording" -i screen-record \
    "Screen recording failed" "Nothing was saved. Details: journalctl --user -u $unit" || true
}

# Dux keeps Do Not Disturb for a few seconds after a cast. Wait for it to end, so that the
# notification pops up, with its Open and Open Folder actions; if it stays on, it is the
# user's, and the notification goes quietly to the notification centre.
cmd_announce() { # FILE RESULT
  local summary="Screen recording saved"
  [[ $2 == success ]] || summary="The recording ended early. What there is was saved"
  for _ in {1..16}; do
    [[ $(dms ipc call notifications getDoNotDisturb 2>/dev/null) == true ]] || break
    sleep 0.5
  done
  dms notify -a "Screen recording" -i screen-record \
    "$summary" "${1##*/}" --file "$1"
}

# One command at a time. Not the ones that the unit runs, during a start or a stop, and not
# while an area is being drawn.
one_at_a_time() { # OPTION for flock
  mkdir -p "$state_dir"
  exec 9>"$state_dir/lock"
  flock "$@" 9
}
case ${1:-toggle} in
region | direct | finished | announce) ;;
# A second press while the first one still starts or saves a recording is one too many.
toggle) one_at_a_time --nonblock || exit 0 ;;
*) one_at_a_time ;;
esac

case ${1:-toggle} in
toggle) cmd_toggle ;;
start) cmd_start ;;
stop) cmd_stop ;;
pick) cmd_pick ;;
region) cmd_region ;;
screen) cmd_screen ;;
direct) cmd_direct "${@:2}" ;;
finished) cmd_finished ;;
announce) cmd_announce "$2" "${3:-}" ;;
*)
  echo "usage: screen-record [toggle|start|stop|pick|region|screen]" >&2
  exit 2
  ;;
esac
