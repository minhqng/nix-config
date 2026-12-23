# removable-drives: says when a USB stick, a disk or a memory card is plugged in, with a
# button that opens it in Dux Files. Nothing is mounted before that click, so a drive plugged
# in while the screen is locked stays untouched.
set -euo pipefail

# As JSON, because lsblk's and findmnt's plain output writes spaces and letters like "ữ" in
# names as \x20.
drive_details() { # DISK: name, size, first partition and what to do with it, each ending in NUL
  # The partitions of a removable disk (or the disk, if it has none) that hold files, apart
  # from boot partitions. HOTPLUG alone misses some USB disks.
  lsblk --json --paths --output PATH,TRAN,RM,HOTPLUG,FSTYPE,PARTTYPENAME,LABEL,MODEL,SIZE,MOUNTPOINT "$1" |
    jq --raw-output0 '.blockdevices[]
      | select(.rm or .hotplug or .tran == "usb" or .tran == "mmc") as $disk
      | [recurse(.children[]?) | select(.fstype != null and .parttypename != "EFI System"
          and (.fstype | test("^(swap|LVM2_member|linux_raid_member)$") | not))]
      | select(length > 0 and .[0].mountpoint == null) # else opened in Dux Files already
      | first((if length == 1 then .[0].label else null end, $disk.model, "Removable drive")
          | select(. != null) | trim | select(. != "")),
        $disk.size, .[0].path,
        # More than one, or one that asks for a passphrase: the sidebar of Dux Files has them.
        (if length > 1 or .[0].fstype == "crypto_LUKS" then "choose" else "open" end)'
}

mount_point() { lsblk --json --output MOUNTPOINT "$1" | jq -r '.blockdevices[0].mountpoint // empty'; }

notify() { dms notify --app-name "Files" --icon drive-removable-media "$@"; }

announce() { # DISK
  local name size part action choice reason
  local -a details
  sleep 1 # for the other partitions of the disk
  mapfile -d "" -t details < <(drive_details "$1")
  ((${#details[@]})) || return 0
  name=${details[0]} size=${details[1]} part=${details[2]} action=${details[3]}

  choice=$(notify --action open=Open -- "$name" "$size drive connected") || return 0
  [[ $choice == open ]] || return 0
  [[ $action == open ]] || exec dfiles open --new-window

  if [[ -z $(mount_point "$part") ]] && ! reason=$(udisksctl mount --block-device "$part" 2>&1); then
    reason=${reason#*GDBus.Error:} # the name of the error, then what the system says
    notify --urgency critical -- "$name cannot be opened" \
      "${reason#*: }. If it was last used with Windows, eject it there first."
    return 0
  fi
  exec dfiles open --new-window "$(mount_point "$part")"
}

declare -A seen=()
while read -r _ _ action path _; do
  [[ $action == add ]] || continue
  # /devices/…/block/sdb/sdb1, or …/block/sdb for the disk itself.
  disk=${path##*/block/}
  disk=/dev/${disk%%/*}
  # Once per disk, however many partitions it has.
  ((SECONDS >= ${seen[$disk]:-0})) || continue
  seen[$disk]=$((SECONDS + 5))
  announce "$disk" &
done < <(udevadm monitor --udev --subsystem-match=block)
