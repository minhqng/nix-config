# screen-capture: the capture key (Super+Shift+S, Print), with the toolbar it opens.
#
#   open     the toolbar over the region selector; without the toolbar, the selector alone
#   select   the toolbar's region selector: says "recording" while a recording runs, and
#            "ready" once the selector is on the screen
#   text     copy the text in an area, or what a QR or bar code in it says
set -euo pipefail

cmd_open() {
  # The toolbar is a plugin of Dux Shell. `dms ipc` succeeds even when nothing answers, so go
  # by the answer: with the plugin off or the shell restarting, the key still takes a region.
  case $(dms ipc call capture toggle 2>/dev/null || true) in
  *CAPTURE_*) ;;
  *) exec dms screenshot region --no-confirm ;;
  esac
}

cmd_select() {
  if systemctl --user is-active --quiet screen-record.service; then echo recording; fi
  dms screenshot region --no-confirm &
  local selector=$!
  trap 'kill "$selector" 2>/dev/null' TERM INT HUP
  while kill -0 "$selector" 2>/dev/null; do
    if niri msg --json layers | jq -e 'any(.[]; .namespace == "dms:screenshot")' >/dev/null; then
      echo ready
      break
    fi
    sleep 0.03
  done
  wait "$selector"
}

# Not kept in the notification history: a QR code can hold a Wi-Fi password.
notify() { dms notify -a "Text recognition" -i screen-text --transient -- "$@" || true; }

cmd_text() {
  local text
  local -a prepare=(-colorspace Gray)
  picture=$(mktemp --tmpdir="${XDG_RUNTIME_DIR:-/tmp}" screen-text.XXXXXX.png)
  trap 'rm -f "$picture"' EXIT
  dms screenshot region --no-confirm --no-file --no-clipboard --stdout >"$picture" || true
  [[ -s $picture ]] || return 0 # cancelled

  text=$(zbarimg --quiet --raw "$picture" 2>/dev/null || true)
  if [[ -z $text ]]; then
    # Tesseract is trained on print: black on white at 300 dpi. Interface text at 13-15 px,
    # light and dark, in the three languages: 2% of the characters wrong prepared like this,
    # 4% with the sizes and the language order around it.
    if [[ $(magick "$picture" -colorspace Gray -format '%[fx:mean<0.5]' info:) == 1 ]]; then
      prepare+=(-negate)
    fi
    text=$(magick "$picture" "${prepare[@]}" -normalize -filter Lanczos -resize 250% png:- |
      tesseract - - -l vie+eng+deu --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//' -e '/./,$!d') || true
  fi
  if [[ -z ${text//[[:space:]]/} ]]; then
    notify "No text found" "Select the text a little more generously, or zoom in first."
    return 0
  fi
  printf '%s' "$text" | dms clipboard copy
  notify "Text copied" "${text:0:200}"
}

case ${1:-open} in
open) cmd_open ;;
select) cmd_select ;;
text) cmd_text ;;
*)
  echo "usage: screen-capture [open|text]" >&2
  exit 2
  ;;
esac
