# emoji-picker: find an emoji or a symbol by name, in English or Vietnamese, and put it into
# the window in use (Super+.). It stays in the clipboard as well.
set -euo pipefail

window() { niri msg --json focused-window | jq -r '.app_id // empty'; }

app=$(window)
choice=$(dms dmenu --prompt "Emoji" --icon mood --placeholder "heart, trái tim, arrow, euro" \
  --no-custom --disable-history --freq-key emoji-picker --input "$EMOJI_LIST") || exit 0
[[ -n $choice ]] || exit 0
printf '%s' "$choice" | dms clipboard copy

# No window had the keyboard, so there is nowhere to paste.
[[ -n $app ]] || exit 0
for _ in {1..40}; do # until the menu has given it back
  [[ $(window) == "$app" ]] && break
  sleep 0.025
done
case $app in
com.mitchellh.ghostty | foot | *[Tt]erminal*) dms clipboard send-paste --shift ;;
*) dms clipboard send-paste ;;
esac
