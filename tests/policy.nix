{
  pkgs,
  lib,
  host,
}:

# Structural guarantees of the built system, checked against the real closure rather than
# re-reading option values: each desktop service has one owner, every default application
# exists, PAM ordering is as documented, and the shell's admin policy is accepted as-is.
let
  inherit (host) config;
  system = config.system.build.toplevel;
  closure = pkgs.closureInfo { rootPaths = [ system ]; };
  user = config.home-manager.users.${config.workstation.user.name};

  # Font packages must be redistributable: proprietary fonts are imported per user at
  # runtime (pkgs/import-windows-fonts), never put in the store or the repository.
  unfreeFonts = lib.filter (
    p: !(lib.all (l: l.free or true) (lib.toList (p.meta.license or [ ])))
  ) config.fonts.packages;

  # From dux-shell core/internal/clipolicy (lockSettingKeys): unknown keys are ignored
  # with a warning, so a typo would silently not lock anything.
  lockSettingKeys = [
    "customPowerActionLock"
    "lockBeforeSuspend"
    "loginctlLockIntegration"
    "lockAtStartup"
    "acLockTimeout"
    "batteryLockTimeout"
    "fadeToLockEnabled"
    "fadeToLockGracePeriod"
    "enableFprint"
    "maxFprintTries"
    "enableU2f"
    "u2fMode"
  ];
in
assert lib.assertMsg (
  unfreeFonts == [ ]
) "unfree font packages in fonts.packages: ${toString (map lib.getName unfreeFonts)}";
pkgs.runCommand "policy"
  {
    nativeBuildInputs = with pkgs; [
      jq
      gnugrep
      gawk
    ];
    allowedLockKeys = builtins.toJSON lockSettingKeys;
  }
  ''
    set -u
    sys=${system}
    etc=$sys/etc
    apps="$sys/sw/share/applications ${user.home.path}/share/applications ${user.home-files}/.local/share/applications"
    fail() { echo "FAIL: $*"; exit 1; }
    ok() { echo "ok   $*"; }

    # Default applications: every desktop file named in mimeapps.list is installed.
    for id in $(grep -v '^\[' $etc/xdg/mimeapps.list | cut -d= -f2 | tr ';' '\n' | sort -u); do
      found=
      for d in $apps; do [ -e "$d/$id" ] && found=1; done
      [ -n "$found" ] || fail "default application $id is not installed"
    done
    ok "all default applications installed"
    grep -qx 'x-scheme-handler/https=brave-origin.desktop' $etc/xdg/mimeapps.list || fail "Brave Origin is not the default browser"
    ok "Brave Origin is the default browser"
    grep -qx 'text/plain=dev.duxlabs.edit.desktop' $etc/xdg/mimeapps.list || fail "Dux Edit is not the default text editor"
    ok "Dux Edit is the default text editor"

    # Every entry of the launcher starts something: its program exists.
    entries=0
    for d in $apps; do
      for f in "$d"/*.desktop; do
        [ -e "$f" ] || continue
        ! grep -qE '^(NoDisplay|Hidden)=true' "$f" || continue
        entries=$((entries + 1))
        command=$(sed -n '/^\[Desktop Entry\]/,/^\[Desktop Action/s/^Exec=//p' "$f" | head -n 1)
        eval "set -- $(printf '%s' "$command" | sed 's/%[a-zA-Z]//g; s/[;&|<>$`()]/\\&/g')"
        while [ "$1" = env ] || [ "''${1#*=}" != "$1" ]; do shift; done
        case $1 in
          /*) [ -x "$1" ] || fail "$(basename "$f") starts $1, which does not exist" ;;
          *) [ -x "$sys/sw/bin/$1" ] || [ -x "${user.home.path}/bin/$1" ] || fail "$(basename "$f") starts $1, which is not installed" ;;
        esac
      done
    done
    ok "all $entries launcher entries start something"

    # Replaced, so absent: Dux 2.2 runs every app on dux-qt-runtime instead of Quickshell, Dux
    # Edit replaces GNOME Text Editor, and Dux Settings configures fcitx5 instead of its
    # separate tool (input-method.nix).
    old=$(grep -E -- '-(quickshell|fcitx5-configtool|gnome-text-editor)-[0-9]' ${closure}/store-paths || true)
    [ -z "$old" ] || fail "replaced packages in the system: $old"
    ok "no Quickshell, fcitx5-configtool or GNOME Text Editor"

    # One tool for each job. Dux GOP is the system monitor, nano and Dux Edit are the plain
    # editors, Disk Usage Analyzer shows what takes the space.
    [ -x $sys/sw/bin/dgop ] || fail "dgop is missing"
    for tool in htop btop vim ncdu duf eza glow lazygit; do
      [ ! -e $sys/sw/bin/$tool ] && [ ! -e ${user.home.path}/bin/$tool ] || fail "$tool does what another tool here does"
    done
    ok "one tool for each job"

    # Exactly one session: niri. No second desktop environment.
    sessions=$(cd ${config.services.displayManager.sessionData.desktops}/share && ls wayland-sessions xsessions 2>/dev/null | grep '\.desktop$' || true)
    [ "$sessions" = "niri.desktop" ] || fail "sessions: $sessions"
    for bin in gnome-shell plasmashell startplasma-wayland xfce4-session sway Hyprland; do
      [ ! -e $sys/sw/bin/$bin ] || fail "second desktop component present: $bin"
    done
    ok "single session (niri)"

    # One owner per session service: Dux Shell provides notifications, the polkit agent and
    # the NetworkManager secret agent, so none of the usual standalone agents may autostart.
    # Autostart entries resolve by file name, the user's directory first (XDG precedence),
    # so a user-level Hidden=true entry masks the system one.
    declare -A seen=()
    for d in ${user.home-files}/.config/autostart $etc/xdg/autostart $sys/sw/etc/xdg/autostart; do
      [ -d "$d" ] || continue
      for f in "$d"/*.desktop; do
        [ -e "$f" ] || continue
        name=$(basename "$f")
        [ -z "''${seen[$name]:-}" ] || continue
        seen[$name]=1
        grep -q '^Hidden=true' "$f" && continue
        case "$name" in
          nm-applet.desktop | polkit-*.desktop | *mate-polkit* | lxpolkit.desktop | blueman.desktop | \
            mako.desktop | dunst.desktop | swaync.desktop | print-applet.desktop)
            fail "competing autostart entry $f" ;;
        esac
      done
    done
    for svc in mako dunst swaync swayidle hypridle nm-applet blueman-applet; do
      [ ! -e $etc/systemd/user/$svc.service ] || fail "competing user service $svc"
    done
    ok "no competing session agents"

    # Portals: Dux Files for file dialogs, GNOME/GTK for the rest (ScreenCast via niri).
    conf=$etc/xdg/xdg-desktop-portal/niri-portals.conf
    grep -qx 'org.freedesktop.impl.portal.FileChooser=dfiles;gtk' $conf || fail "FileChooser routing: $(cat $conf)"
    for p in dfiles gnome gtk; do
      [ -e $sys/sw/share/xdg-desktop-portal/portals/$p.portal ] || fail "portal backend $p missing"
    done
    ok "portal routing"

    # Dux admin policy parses and only uses keys the shell honours.
    jq -e '.policy_version == 1 and .immutable_system == true' $etc/dms/cli-policy.json >/dev/null || fail "cli-policy.json"
    jq -e --argjson allowed "$allowedLockKeys" '(.lock_settings // {}) | keys - $allowed | length == 0' \
      $etc/dms/cli-policy.json >/dev/null || fail "unknown lock_settings key in cli-policy.json"
    ok "Dux admin policy"

    # PAM: fingerprint is offered before the password for sudo and polkit; login, the
    # greeter and the lock screen take the password (it unlocks the GNOME keyring), with
    # the lock screen's fingerprint path running separately.
    firstAuth() { awk '$1 == "auth" && $3 ~ /pam_(fprintd|unix)\.so$/ { n = split($3, p, "/"); print p[n]; exit }' $etc/pam.d/$1; }
    for s in sudo polkit-1; do
      [ "$(firstAuth $s)" = pam_fprintd.so ] || fail "$s: fingerprint not first"
    done
    for s in login greetd dankshell; do
      [ -e $etc/pam.d/$s ] || fail "missing PAM service $s"
      ! grep -q pam_fprintd $etc/pam.d/$s || fail "$s must not wait for the fingerprint reader"
    done
    # greetd stacks the login service (substack/include), which carries pam_gnome_keyring.
    grep -qE "^auth +substack +login" $etc/pam.d/greetd || fail "greetd does not stack login"
    grep -q pam_gnome_keyring $etc/pam.d/login || fail "login does not unlock the keyring"
    # A script, or a user with the lid closed, must not wait half a minute for a finger.
    grep -qE 'pam_fprintd\.so .*timeout=10( |$)' $etc/pam.d/sudo || fail "sudo waits too long for a finger"
    ok "PAM ordering"

    # Docker starts when it is used, never by itself, and with it every container that asks to
    # be restarted.
    for unit in docker-prune.timer multi-user.target.wants/docker.service; do
      [ ! -e $etc/systemd/system/$unit ] || fail "$unit starts Docker"
    done
    ok "Docker waits until it is used"

    # Nothing listens remotely by default.
    [ ! -e $etc/systemd/system/sshd.service ] || fail "sshd enabled"
    ok "no sshd"

    # The niri configuration is the validated, Nix-built file.
    [ -L ${user.home-files}/.config/niri/config.kdl ] || fail "niri config not managed"
    grep -q 'include optional=true "dms/binds.kdl"' ${user.home-files}/.config/niri/config.kdl || fail "dms binds include"
    ok "niri configuration"

    # XDG user directories are well-formed (Home Manager wraps extraConfig keys itself).
    ! grep -q "XDG_XDG_\|_DIR_DIR" ${user.home-files}/.config/user-dirs.dirs || fail "malformed user-dirs.dirs"
    grep -q "^XDG_SCREENSHOTS_DIR=" ${user.home-files}/.config/user-dirs.dirs || fail "screenshots directory"
    ok "XDG user directories"

    touch $out
  ''
