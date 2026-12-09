# shellcheck shell=bash
# import-windows-fonts: copy a locally licensed Windows font collection into the user's
# font directory. Fonts stay on this machine: they are never added to Git or the Nix store.

set -euo pipefail

dest="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/windows"
windows_label="WIN_OS"

usage() {
  cat <<EOF
Usage:
  import-windows-fonts DIR...          import fonts from directories (e.g. a copy of C:\\Windows\\Fonts)
  import-windows-fonts --from-windows  mount the Windows partition (label $windows_label) read-only,
                                       import C:\\Windows\\Fonts and per-user fonts, then unmount
  import-windows-fonts --list          list imported font families
  import-windows-fonts --remove        delete all imported fonts

Fonts are copied as regular files to:
  $dest
(ONLYOFFICE ignores symlinked fonts.) Existing identical files are skipped.

Licensing: fonts shipped with Windows are licensed for use with that Windows licence on
this device. Keep them out of public repositories and shared images.
EOF
}

import_dir() {
  local src=$1 count=0 file name target
  [[ -d $src ]] || {
    echo "skip: $src is not a directory" >&2
    return 0
  }
  while IFS= read -r -d '' file; do
    name=$(basename "$file")
    target="$dest/$name"
    if [[ -e $target ]] && cmp -s "$file" "$target"; then
      continue
    fi
    install -m 0644 "$file" "$target"
    count=$((count + 1))
  done < <(find -L "$src" -maxdepth 1 -type f \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' -o -iname '*.otc' \) -print0)
  echo "imported $count new font file(s) from $src"
}

from_windows() {
  local device mountpoint mounted_here=0
  device="/dev/disk/by-label/$windows_label"
  [[ -e $device ]] || {
    echo "No partition labelled $windows_label found." >&2
    exit 1
  }

  mountpoint=$(findmnt -n -o TARGET --source "$(readlink -f "$device")" | head -n1 || true)
  if [[ -z $mountpoint ]]; then
    # Read-only: nothing on the Windows partition is modified, and a hibernated
    # ("Fast Startup") Windows volume stays consistent.
    udisksctl mount --block-device "$device" --options ro --no-user-interaction >/dev/null
    mounted_here=1
    mountpoint=$(findmnt -n -o TARGET --source "$(readlink -f "$device")" | head -n1)
  fi
  # shellcheck disable=SC2064
  [[ $mounted_here == 1 ]] && trap "udisksctl unmount --block-device '$device' --no-user-interaction >/dev/null || true" EXIT

  local dir
  for dir in "$mountpoint"/[Ww]indows/[Ff]onts "$mountpoint"/Users/*/AppData/Local/Microsoft/Windows/Fonts; do
    # Unmatched globs stay literal; an `if` keeps a missing directory from failing the loop.
    if [[ -d $dir ]]; then
      import_dir "$dir"
    fi
  done
}

# Families in the imported files (fc-scan reads the files themselves; fc-list would take
# the directory as a font pattern).
families() {
  find "$dest" -maxdepth 1 -type f -print0 |
    xargs -0 -r fc-scan --format '%{family[0]}\n' | LC_ALL=C sort -u
}

main() {
  if (($# == 0)); then
    usage
    exit 1
  fi

  case $1 in
    -h | --help)
      usage
      exit 0
      ;;
    --list)
      [[ -d $dest ]] || exit 0
      families
      exit 0
      ;;
    --remove)
      rm -rf -- "$dest"
      fc-cache -f
      echo "removed $dest"
      exit 0
      ;;
  esac

  mkdir -p "$dest"
  if [[ $1 == --from-windows ]]; then
    from_windows
  else
    local dir
    for dir in "$@"; do
      import_dir "$dir"
    done
  fi

  fc-cache -f "$dest"
  echo "$(families | wc -l) families available from $dest"
  echo "Restart running applications (ONLYOFFICE: also clear its font cache by restarting it) to see new fonts."
}

main "$@"
