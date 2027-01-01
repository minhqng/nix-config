{ lib, pkgs, ... }:

# Dux Modular Shell and its official companion applications, from nixpkgs (tagged
# upstream releases built by Hydra) rather than the upstream git flakes. Until the pinned
# nixpkgs reaches Dux 2.2, its packages and modules come from pkgs/dux and
# dux-backport.nix, which retire on their own. Since 2.2 every Dux application runs on
# the shared dux-qt-runtime library; Quickshell is no longer used.
#
# Service ownership inside the session (one owner each, no competing daemons):
#   dms.service      bar, launcher, notifications (org.freedesktop.Notifications),
#                    polkit agent, OSDs, lock screen + idle/DPMS/suspend policy,
#                    clipboard history, night light, wallpaper + matugen theming
#   dfiles.service   file manager, org.freedesktop.FileManager1, portal FileChooser
#   dsearch.service  file index for the launcher and Dux Files
#   dcal.service     calendar sync and reminders (calendar backend for the shell); starts at
#                    login only when the calendar holds something
#
# Dux GOP (`dgop`) is the system monitor library behind the bar's CPU, memory and disk
# widgets and the process list; the shell has it built in. The package adds it as a
# command (`dgop top`, `dgop cpu`, `dgop processes`, ...), no service.
let
  # Admin policy read by `dms` on every start (core/internal/clipolicy). NixOS owns the
  # compositor configuration, PAM and packages, so `dms setup` (which writes them; matched
  # by prefix, so every setup subcommand) is blocked. The shell's own Settings are not
  # affected: per-user preferences stay editable.
  cliPolicy = {
    policy_version = 1;
    immutable_system = true;
    blocked_commands = [ "setup" ];
    message = "This workstation is managed declaratively from ~/nix-config (NixOS). Change it there and rebuild; per-user preferences remain available in Settings.";
  };

  # Without an account, a calendar, an event or a task there is nothing to synchronise or to
  # remind of, and the hidden calendar takes 100 MB. An unreadable database counts as in use.
  calendarInUse = pkgs.writeShellScript "calendar-in-use" ''
    db=''${XDG_DATA_HOME:-$HOME/.local/share}/dankcal/dankcal.db
    [ -e "$db" ] || exit 1
    rows=$(${lib.getExe pkgs.sqlite} -readonly "$db" "SELECT count(*) FROM (
      SELECT 1 FROM accounts UNION ALL SELECT 1 FROM calendars
      UNION ALL SELECT 1 FROM events UNION ALL SELECT 1 FROM tasks)") || exit 0
    [ "$rows" -gt 0 ]
  '';
in
{
  imports = [ ./dux-backport.nix ];

  programs = {
    dux-shell = {
      enable = true;
      # dms.service is wanted by graphical-session.target, which niri.service activates.
      systemd.enable = true;
      # The toolbar of the capture key; switched on in modules/home/desktop/dux.nix.
      plugins.captureToolbar.src = pkgs.workstation.screen-capture.toolbar;
    };

    dux-files = {
      enable = true;
      systemd.enable = true;
      portal.enable = true;
    };

    dux-search.enable = true;

    dux-calendar = {
      enable = true;
      systemd.enable = true;
    };

    # Text and Markdown editor (new in 2.2); the default for plain text (default-apps.nix).
    # Opens and saves root-owned files through pkexec, like Dux Files.
    dux-edit.enable = true;
  };

  # The Calendar entry of the launcher (`dcal open`) starts it whenever it does not run. The
  # shell looks for it only in the first 100 seconds of a session, so its calendar card shows a
  # first event or account from the next login on.
  systemd.user.services.dcal.serviceConfig.ExecCondition = calendarInUse;

  environment.etc."dms/cli-policy.json".text = builtins.toJSON cliPolicy;

  # Dux runs its administrator actions through `pkexec` (behind its polkit agent's prompt):
  # "Reboot to <entry>" (efibootmgr --bootnext), the battery charge limit, the task manager's
  # actions on other users' processes and its root view (dms sysmon-helper), and user
  # management. NixOS 26.11 made the setuid pkexec wrapper opt-in; without it every one of
  # these fails with "pkexec must be setuid root". GNOME and Cinnamon opt in the same way.
  security.polkit.enablePkexecWrapper = true;

  # Lock-screen password stack, owned by NixOS like every other PAM service. Without it the
  # shell falls back to a copy of the login stack that `dms auth resolve-lock` writes into
  # the user's state directory. No fprintd module here: the lock screen runs fingerprint
  # in parallel through its bundled stack (patched to store paths in nixpkgs), so typing
  # the password never waits for the reader.
  security.pam.services.dankshell = { };

  # Session services Dux Shell talks to over D-Bus.
  services = {
    accounts-daemon.enable = true; # user avatar and real name
    # Accessibility bus (screen readers, Chromium/Electron accessibility trees).
    gnome.at-spi2-core.enable = true;
    # Location for weather and automatic night light; demo agent grants per-app access.
    geoclue2 = {
      enable = true;
      # As long as the shell runs, GeoClue scans the Wi-Fi channels for it every five minutes, and
      # each time everything on the air is late by 30 to 110 ms for three to six seconds. Once an
      # hour is enough for the weather: it also takes note of every other scan, such as the one
      # with which NetworkManager finds the network in a new place. (A program that asks for the
      # street still gets a scan every ten seconds.) There is no setting for this; when the source
      # no longer has the old value, the build fails here.
      package = pkgs.geoclue2.overrideAttrs (old: {
        postPatch = old.postPatch + ''
          substituteInPlace src/gclue-wifi.c \
            --replace-fail 'WIFI_SCAN_TIMEOUT_LOW_ACCURACY  300' 'WIFI_SCAN_TIMEOUT_LOW_ACCURACY  3600'
        '';
      });
    };
  };

  environment.systemPackages = [
    # Coloured like the shell: Dux renders the theme into ~/.config/dgop/colors.json
    # (Settings > Theme > Apps, "dgop").
    pkgs.dux-gop
    # Dux Icons' command (new in 2.2). The shell builds the desktop's icon pack itself
    # (modules/home/desktop/dux.nix); the command builds packs by hand, with other colours,
    # shapes or inherited themes.
    pkgs.dux-icons
  ];
}
