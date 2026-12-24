# shellcheck shell=bash
# terminal-power: no cursor trail in Ghostty while the laptop runs on its battery.
#
# Ghostty draws a custom shader without pause while a terminal has the focus, and niri every
# one of those frames again, whether the cursor moves or not. Ghostty has no setting that
# depends on the power source, so this keeps a file that its configuration includes
# (modules/home/apps/terminal.nix) and has it read again when the source changes.

set -euo pipefail

readonly file="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/power.conf"
readonly upower=org.freedesktop.UPower path=/org/freedesktop/UPower
readonly ghostty=com.mitchellh.ghostty

apply() { # whether on battery: true or false
  if [[ $1 == true ]]; then
    [[ -e $file ]] && return
    mkdir -p "${file%/*}"
    echo "custom-shader =" >"$file"
  else
    [[ -e $file ]] || return 0
    rm -f "$file"
  fi
  # Fails when Ghostty is not running; it must not be started for this.
  busctl --user --auto-start=no call "$ghostty" /com/mitchellh/ghostty \
    org.gtk.Actions Activate 'sava{sv}' reload-config 0 0 >/dev/null 2>&1 || true
}

# "is owned by" comes at the start and whenever UPower has been restarted.
coproc changes { gdbus monitor --system --dest "$upower" --object-path "$path"; }
# shellcheck disable=SC2154 # set by coproc
while read -r line <&"${changes[0]}"; do
  case $line in
    *"is owned by"*)
      state=$(busctl get-property "$upower" "$path" "$upower" OnBattery) || continue
      apply "${state#b }"
      ;;
    *"'OnBattery': <true>"*) apply true ;;
    *"'OnBattery': <false>"*) apply false ;;
  esac
done
