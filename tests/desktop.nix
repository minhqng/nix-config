{ inputs, pkgs, ... }:

# The niri + Dux session after signing in (tests/session.nix): service owners, the wallpaper
# until Dux Shell draws it, portals, input method, terminal, display modes, the clipboard,
# default applications, light and dark, and the showcase.
#
# Interactive debugging:
#   nix build .#checks.x86_64-linux.desktop.driverInteractive && ./result/bin/nixos-test-driver
let
  session = import ./session.nix { inherit inputs pkgs; };
  inherit (session) user wallpaper;
in
pkgs.testers.runNixOSTest {
  name = "dux-desktop";
  inherit (session) node;

  globalTimeout = 1800;

  nodes.machine = session.machine;

  testScript = ''
    import re
  ''
  + session.signIn
  + ''
    with subtest("Dux Shell and companion services own the session"):
        for unit in ["dms.service", "dfiles.service"]:
            wait_user_unit(unit)
        print(as_user("niri msg version"))
        # Notifications are served by the shell's interface process (`dms qs`, dux-qt-runtime
        # in-process), not a standalone daemon.
        wait_as_user(
            "busctl --user status org.freedesktop.Notifications | grep -E '^CommandLine=.*/libexec/dms qs '"
        )
        as_user("notify-send 'VM test' 'Notification delivered'")
        # Until niri frees the frames of a locked screen that is off, Dux must not draw them
        # with its render control: it filled the memory within half an hour. dux.nix turns it
        # on again for the niri that does.
        shell = "$(systemctl --user show -P MainPID dms.service)"
        as_user(
            "jq -e .renderControlEnabled ~/.config/dms/settings.json || "
            f"pgrep -P {shell} -f 'dms qs' | xargs -I{{}} cat /proc/{{}}/environ | tr '\\0' '\\n' | grep -qx QS_DISABLE_RENDER_CONTROL=1"
        )
        # Dux Icons (a managed key): the shell builds the pack from the theme, with Adwaita
        # and hicolor behind it for the icons it does not draw, and sets it for GTK (dconf;
        # `gsettings` finds no schemas in this shell) and Qt.
        wait_as_user(
            "grep -qx 'Inherits=Adwaita,hicolor' ~/.local/share/icons/dux-icons-dms-*/index.theme"
        )
        wait_as_user("dconf read /org/gnome/desktop/interface/icon-theme | grep -q dux-icons-dms-")
        as_user("grep -q '^icon_theme=dux-icons-dms-' ~/.config/qt6ct/qt6ct.conf")
        # Dux GOP's command reads the same metrics as the bar's widgets.
        as_user("dgop memory --json | jq -e '.total > 0'")
        machine.sleep(timedelta(seconds=5))
        machine.screenshot("02-session")

    with subtest("key bindings reach commands and Dux IPC functions that exist"):
        # Dux's IPC registry as the running shell reports it (the targets `dms ipc --help` lists).
        registry = {}
        for line in as_user("dms ipc --help").splitlines():
            target, _, functions = line.strip().partition(" ")
            if line.startswith("  ") and functions:
                registry[target] = {f.strip() for f in functions.split(",")}
        assert registry, "dms ipc --help listed no targets"
        config = as_user("cat ~/.config/niri/config.kdl")
        calls = set(re.findall(r'spawn "dms" "ipc" "call" "([^"]+)" "([^"]+)"', config))
        unknown = sorted(f"{t} {f}" for t, f in calls if f not in registry.get(t, ()))
        assert calls and not unknown, f"no such Dux IPC function: {unknown}"
        # niri spawns with the user manager's environment, not a login shell's.
        path = as_user("systemctl --user show-environment | sed -n 's/^PATH=//p'").strip()
        for command in sorted(set(re.findall(r'\bspawn "([^"]+)"', config))):
            as_user(f"PATH={shlex.quote(path)}; command -v {shlex.quote(command)}")
        # niri validates actions in binds, not the ones spawned through `niri msg action`.
        for action in sorted(set(re.findall(r'spawn "niri" "msg" "action" "([^"]+)"', config))):
            as_user(f"niri msg action {shlex.quote(action)} --help >/dev/null")

    with subtest("bar pop-outs are blanked in screencasts"):
        # The bar's clipboard history and notification centre are pop-outs, drawn on one
        # surface per screen; a screencast rule must match the namespace niri reports for
        # it, or they would show in meetings and recordings.
        as_user("dms ipc call control-center toggle")
        wait_as_user("niri msg --json layers | jq -e 'any(.[]; .namespace == \"dms:popout\")'")
        namespaces = {layer["namespace"] for layer in json.loads(as_user("niri msg --json layers"))}
        config = as_user("cat ~/.config/niri/config.kdl")
        blanked = [
            pattern
            for rule in re.findall(r"^layer-rule \{\n(.*?)^\}", config, re.M | re.S)
            if 'block-out-from "screencast"' in rule
            for pattern in re.findall(r'match namespace="([^"]+)"', rule)
        ]
        assert any(re.search(p, "dms:popout") for p in blanked), f"no screencast rule for dms:popout: {blanked}"
        print("layer namespaces with a pop-out open:", sorted(namespaces))
        as_user("dms ipc call control-center toggle")
        wait_as_user("[ \"$(dms ipc call control-center status)\" = hidden ]")

    with subtest("pkexec reaches polkit for Dux's administrator actions"):
        # Reboot targets, battery charge mode, the task manager's root actions.
        as_user('[ "$(command -v pkexec)" = /run/wrappers/bin/pkexec ] && [ -u /run/wrappers/bin/pkexec ]')
        out = machine.succeed(user_cmd("pkexec --disable-internal-agent true 2>&1 || true"))
        assert "must be setuid root" not in out, out
        # From the session, Dux's agent asks in a window of its own; niri.kdl blanks it in
        # every capture by this app ID and title.
        prompt = "any(.[]; .app_id == \"dev.duxlabs.shell\" and .title == \"Authentication\")"
        as_user(
            "systemd-run --user --quiet --collect --unit=pkexec-prompt "
            "-- /run/wrappers/bin/pkexec $(command -v true)"
        )
        wait_as_user(f"niri msg --json windows | jq -e '{prompt}'", timeout=30)
        machine.screenshot("02-polkit-prompt")
        machine.send_key("esc")
        wait_as_user(f"! niri msg --json windows | jq -e '{prompt}'", timeout=30)

    with subtest("the wallpaper shows from the start and Dux Shell takes it over"):
        journal = "journalctl --user -u wallpaper-preload -o cat"
        wait_as_user(f"{journal} | grep -q 'handing over'", timeout=120)
        preload_log = as_user(journal)
        print(preload_log)
        assert "Showing ${wallpaper} on " in preload_log, "the preloaded wallpaper was not the session's"
        # (nixpkgs wraps it: the process is called .swaybg-wrapped.)
        wait_as_user("! pgrep -f '[s]waybg'", timeout=10)

    with subtest("portals: screencast and file chooser"):
        introspect = wait_as_user(
            "busctl --user introspect org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop"
        )
        for iface in ["ScreenCast", "Screenshot", "FileChooser", "Settings", "Inhibit"]:
            assert f"org.freedesktop.portal.{iface}" in introspect, f"portal {iface} missing"
        # The Dux Files backend is D-Bus activatable for the FileChooser portal.
        as_user("busctl --user list --activatable | grep -q org.freedesktop.impl.portal.desktop.dfiles")

    with subtest("Fcitx5: German (US) and Lotus"):
        machine.wait_until_succeeds("pgrep -u ${user} -f bin/fcitx5", timeout=timedelta(minutes=2))
        fcitx = "busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1"
        wait_as_user(f"{fcitx} AvailableInputMethods | grep -q lotus", timeout=60)
        # The profile Home Manager wrote: German (US) with its own layout (de-us), then Lotus.
        wait_as_user(
            f"{fcitx} InputMethodGroupInfo s Default "
            """| grep -qF '"us" 2 "keyboard-de-us" "" "lotus" ""'""",
            timeout=60,
        )
        # Clipboard history belongs to Dux: fcitx5's own clipboard addon is disabled.
        # GetAddons: name, label, comment, category, configurable, enabled.
        as_user(
            f"{fcitx} GetAddons --json=short | "
            "jq -e '.data[0][] | select(.[0] == \"clipboard\") | .[5] == false'"
        )

    with subtest("mpv speaks MPRIS, so the media keys and Dux's media panel reach it"):
        as_user(
            "systemd-run --user --quiet --collect --unit=mpv-test "
            "-- $(command -v mpv) --idle=yes --vo=null --ao=null"
        )
        # mpv-mpris names each player with an instance suffix: org.mpris.MediaPlayer2.mpv.instance-*
        wait_as_user(
            "busctl --user list --no-legend | grep -q '^org\\.mpris\\.MediaPlayer2\\.mpv\\.'",
            timeout=30,
        )
        as_user("systemctl --user stop mpv-test.service")

    with subtest("terminal opens as a niri window"):
        as_user("niri msg action spawn -- ghostty")
        wait_as_user("niri msg --json windows | grep -q com.mitchellh.ghostty", timeout=60)
        machine.sleep(timedelta(seconds=3))
        machine.screenshot("03-terminal")

    with subtest("a terminal at rest is not drawn again and again"):
        # The cursor trail's animation ends with the trail (pkgs/ghostty). Left to itself, it
        # takes all the processor time that software rendering can get: 11 s against 1 s here.
        # CI's runner needs two to three times as much for the same work, hence the wide limit.
        def terminal_seconds():
            stat = machine.succeed("cat /proc/$(pgrep -o -x .ghostty-wrappe)/stat")
            return sum(map(int, stat.rpartition(")")[2].split()[11:13])) / 100

        before = terminal_seconds()
        machine.sleep(timedelta(seconds=5))
        spent = terminal_seconds() - before
        print(f"processor time in 5 s of rest: {spent:.2f} s")
        assert spent < 7, f"the terminal took {spent:.2f} s of processor time in 5 s of rest"

    with subtest("an empty calendar does not run from login, and opens when it is asked for"):
        assert as_user("systemctl --user show -P Result dcal.service").strip() == "exec-condition"
        machine.fail("pgrep -f libexec/dcal")
        as_user("niri msg action spawn -- dcal open")
        wait_as_user("niri msg --json windows | jq -e 'any(.[]; .app_id == \"dev.duxlabs.calendar\")'", timeout=60)
        as_user("dcal kill")
        wait_as_user("! niri msg --json windows | jq -e 'any(.[]; .app_id == \"dev.duxlabs.calendar\")'")

    with subtest("German (US): Right Alt types umlauts through fcitx5"):
        # Real key codes (QEMU) through niri's US keymap, fcitx5's de(us) key state and
        # text-input-v3 into Ghostty: German is the input method active at login.
        # Typed at a human pace: committed characters and plain keys reach the app by
        # different paths, so keys sent within one frame of each other (only a machine
        # can) may arrive swapped.
        pace = timedelta(milliseconds=300)

        def type_keys(*keys):
            for key in keys:
                machine.send_key(key)
                machine.sleep(pace)

        machine.send_chars("echo ")
        machine.sleep(pace)
        type_keys("alt_r-a", "alt_r-o", "alt_r-u", "alt_r-s", "shift-alt_r-a", "alt_r-e")
        machine.send_chars(" > /tmp/umlauts\n")
        machine.wait_until_succeeds("grep -qx 'äöüßÄ€' /tmp/umlauts", timeout=timedelta(seconds=30))
        # AltGr+c is Compose: then , " gives the German low quote.
        machine.send_chars("echo ")
        machine.sleep(pace)
        type_keys("alt_r-c", "comma", "shift-apostrophe")
        machine.send_chars(" > /tmp/compose\n")
        machine.wait_until_succeeds("grep -qx '„' /tmp/compose", timeout=timedelta(seconds=30))
        machine.send_chars("clear\n")

    with subtest("key bindings work when pressed"):
        # Real key presses through QEMU: niri's bindings, the commands they spawn and
        # Dux's IPC, end to end.
        dnd = "dms ipc call notifications getDoNotDisturb"
        machine.send_key("meta_l-alt-d")
        wait_as_user(f'[ "$({dnd})" = true ]', timeout=20)
        machine.send_key("meta_l-alt-d")
        wait_as_user(f'[ "$({dnd})" = false ]', timeout=20)
        focused = "niri msg --json workspaces | jq -e '.[] | select(.is_focused) | .idx == {}'"
        wait_as_user(focused.format(1), timeout=20)
        machine.send_key("meta_l-2")
        wait_as_user(focused.format(2), timeout=20)
        machine.send_key("meta_l-backspace")
        wait_as_user(focused.format(1), timeout=20)

    with subtest("screen capture works for presentation mirroring"):
        output = next(iter(json.loads(as_user("niri msg --json outputs"))))
        as_user(
            "systemd-run --user --quiet --collect --unit=wl-mirror-test "
            f"--setenv=WAYLAND_DISPLAY=$WAYLAND_DISPLAY -- $(command -v wl-mirror) {output}"
        )
        wait_as_user("niri msg --json windows | grep -q at.yrlf.wl_mirror", timeout=60)
        machine.sleep(timedelta(seconds=5))
        # Still running: niri accepted the capture request instead of failing it.
        as_user("systemctl --user is-active --quiet wl-mirror-test.service")
        machine.screenshot("04-mirror")
        as_user("systemctl --user stop wl-mirror-test.service")

    with subtest("screen-record: the key starts a recording; a failure is reported"):
        # gpu-screen-recorder refuses the VM's software OpenGL (llvmpipe) before it opens the
        # portal, so the source dialog and the encoder are hardware checks (validation.md).
        # This covers the key, the unit, the failure notification and the clean-up.
        unit = "screen-record.service"
        as_user(
            "systemd-run --user --quiet --collect --unit=notify-watch -- busctl --user monitor "
            "--match=type=method_call,interface=org.freedesktop.Notifications,member=Notify"
        )
        wait_as_user("journalctl --user -u notify-watch.service | grep -q Monitoring", timeout=30)
        machine.send_key("meta_l-alt-v")
        wait_as_user(
            "journalctl --user -u notify-watch.service | grep -q 'Screen recording failed'",
            timeout=60,
        )
        wait_as_user(f"! systemctl --user is-active --quiet {unit}", timeout=15)
        as_user('test -z "$(find "$(xdg-user-dir VIDEOS)/Screencasts" -type f)"')
        as_user('test ! -e "$HOME/.local/state/screen-record/current-file"')
        as_user("systemctl --user stop notify-watch.service")

    with subtest("display-mode: modes and the unplug guard"):
        # The VM has no eDP panel, so its single output plays the external display.
        print(as_user("display-mode status"))
        # A display no mirror moved keeps the place the user gave it.
        position = f"niri msg --json outputs | jq -r '.\"{output}\".logical | \"\\(.x),\\(.y)\"'"
        as_user(f"niri msg output {output} position set 120 80")
        as_user("display-mode external")
        assert as_user(position).strip() == "120,80", as_user(position)
        as_user("systemctl --user is-active --quiet display-mode-guard.service")
        assert "mode: external" in as_user("display-mode status")
        as_user("display-mode extend")
        assert as_user(position).strip() == "120,80", as_user(position)
        as_user("! systemctl --user is-active --quiet display-mode-guard.service")
        assert "mode: extend" in as_user("display-mode status")
        as_user(f"niri msg output {output} position auto")
        # Guard path for an unplugged display: restores the layout and exits on its own.
        as_user("timeout 20 display-mode --output HDMI-A-9 watch external")
        # The VM's own output is still on (niri lists one that is off as well).
        wait_as_user(f"niri msg --json outputs | jq -e '.\"{output}\".logical'", timeout=10)
        # Guard path for a mirror whose wl-mirror is gone for good: falls back to Extend and
        # exits on its own instead of leaving the display parked with nothing on it.
        as_user(f"timeout 20 display-mode --output {output} watch mirror")
        # A mirror that systemd restarts is not gone: the guard stays through the stop hook
        # (unit "deactivating") and the restart delay, and falls back only once systemd
        # gives up. The stand-in fails after 3 s and its stop hook takes 3 s, like a release
        # that waits for the Do Not Disturb lock.
        as_user(
            "systemd-run --user --quiet --collect --unit=display-mode-mirror "
            "--property=Restart=on-failure --property=RestartSec=1 "
            "--property=StartLimitIntervalSec=60 --property=StartLimitBurst=3 "
            "--property=ExecStopPost=$(command -v sleep)\\ 3 "
            "-- $(command -v sh) -c 'sleep 3; exit 1'"
        )
        as_user(
            "systemd-run --user --quiet --collect --unit=guard-test "
            f"-- $(command -v display-mode) --output {output} watch mirror"
        )
        machine.sleep(timedelta(seconds=12))  # past the first stop hook (3-6 s) and restart (7 s)
        as_user("systemctl --user is-active --quiet guard-test.service")
        wait_as_user("! systemctl --user is-active --quiet guard-test.service", timeout=40)
        as_user("! systemctl --user is-active --quiet display-mode-mirror.service")

    with subtest("display-mode: display changes never interleave"):
        lock = "$XDG_RUNTIME_DIR/display-mode/mode.lock"
        as_user(
            "systemd-run --user --quiet --collect --unit=mode-lock-holder "
            f'-- flock "{lock}" sleep 60'
        )
        wait_as_user(f'! flock --nonblock "{lock}" true', timeout=10)
        # Waits for the change in progress instead of running alongside it.
        as_user("timeout 3 display-mode extend; test $? -eq 124")
        as_user("systemctl --user stop mode-lock-holder.service")
        as_user("timeout 10 display-mode extend")

    with subtest("display-mode: Do Not Disturb is held while mirroring"):
        # The mirror unit runs hold-dnd/release-dnd as ExecStartPre/ExecStopPost and the
        # guard runs renew-dnd; run them the same way, as transient units of the user manager.
        call = "dms ipc call notifications"
        hook = "systemd-run --user --quiet --wait --collect -- $(command -v display-mode)"
        lease = "$HOME/.local/state/display-mode/dnd-lease"

        def dnd() -> tuple[bool, int]:
            on = as_user(f"{call} getDoNotDisturb").strip() == "true"
            return on, int(as_user(f"{call} getDoNotDisturbUntil").strip())

        def now_ms() -> int:
            return int(as_user("date +%s%3N").strip())

        # Off: held as a lease of a few minutes, renewed, then left to Dux's own timer.
        assert dnd() == (False, 0)
        as_user(f"{hook} hold-dnd")
        on, until = dnd()
        assert on and until > now_ms() + 4 * 60_000, "mirroring did not hold Do Not Disturb"
        as_user(f"{call} enableDoNotDisturbUntil {now_ms() + 60_000}")
        as_user(f'echo "$({call} getDoNotDisturbUntil) 0" >"{lease}"')  # about to run out
        as_user(f"{hook} renew-dnd")
        assert dnd()[1] > now_ms() + 4 * 60_000, "the guard did not renew the lease"
        as_user(f"{hook} release-dnd")
        wait_as_user(f'[ "$({call} getDoNotDisturb)" = false ]', timeout=15)

        # Do Not Disturb the user turned on indefinitely stays theirs.
        as_user(f"{call} enableDoNotDisturbIndefinitely")
        as_user(f"{hook} hold-dnd")
        as_user(f"{hook} release-dnd")
        assert dnd() == (True, 0), "the user's Do Not Disturb was taken over"

        # A timed one is kept on through the mirror and restored afterwards.
        as_user(f"{call} enableDoNotDisturbFor 1")
        user_until = dnd()[1]
        as_user(f"{hook} hold-dnd")
        assert dnd()[1] > user_until, "a timed Do Not Disturb could run out mid-talk"
        as_user(f"{hook} release-dnd")
        assert dnd() == (True, user_until), "the user's timed Do Not Disturb was not restored"
        as_user(f"{call} disableDoNotDisturb")

        # Dux not answering (restarting): the lease is kept for the guard's next round.
        no_dux = (
            "stub=$(mktemp -d) && printf '#!/bin/sh\\nexit 1\\n' >\"$stub/dms\""
            ' && chmod +x "$stub/dms" && PATH="$stub:$PATH"'
        )
        due = f"{now_ms() + 60_000} 0"
        as_user(f'mkdir -p "$(dirname "{lease}")" && echo "{due}" >"{lease}"')
        as_user(f"{no_dux} display-mode renew-dnd")
        assert as_user(f'cat "{lease}"').strip() == due, "a restarting shell dropped the lease"

        # It ran out while Dux was not answering (Dux ends an expired one when it starts):
        # taken again, because the mirror is still running.
        as_user(f'echo "{now_ms() - 1000} 0" >"{lease}"')
        as_user(f"{hook} renew-dnd")
        on, until = dnd()
        assert on and until > now_ms() + 4 * 60_000, "an expired lease was not taken again"

        # Switched off by the user while mirroring: theirs, the lease is dropped.
        as_user(f"{call} disableDoNotDisturb")
        as_user(f'echo "{now_ms() + 60_000} 0" >"{lease}"')
        as_user(f"{hook} renew-dnd")
        as_user(f'! test -e "{lease}"')
        assert dnd() == (False, 0)

        # The session ended while mirroring over the user's own timed Do Not Disturb: the
        # next session start restores the user's deadline.
        user_until = now_ms() + 2 * 60_000
        held = user_until + 2 * 60_000
        as_user(f"{call} enableDoNotDisturbUntil {held}")
        as_user(f'echo "{held} {user_until}" >"{lease}"')
        as_user("systemctl --user start display-mode-settle.service")
        assert dnd() == (True, user_until), "the user's deadline was not restored"
        as_user(f'! test -e "{lease}"')
        # Without a lease left, the unit does not even run.
        as_user("systemctl --user start display-mode-settle.service")
        result = "systemctl --user show -P ConditionResult display-mode-settle.service"
        assert as_user(result).strip() == "no"
        as_user(f"{call} disableDoNotDisturb")

    with subtest("display-mode: one menu at a time"):
        # The display key can arrive twice for one press (XF86Display and Super+P).
        lock = "$XDG_RUNTIME_DIR/display-mode/menu.lock"
        as_user(
            "systemd-run --user --quiet --collect --unit=display-menu-test "
            "-- $(command -v display-mode) menu"
        )
        wait_as_user(f'! flock --nonblock "{lock}" true', timeout=30)
        # A second press returns at once, before asking Dux for a menu (a `dms` stub first on
        # PATH would record the request), and the first menu stays open.
        as_user(
            "stub=$(mktemp -d) && printf '#!/bin/sh\\ntouch %s/asked\\n' \"$stub\" >\"$stub/dms\""
            ' && chmod +x "$stub/dms" && PATH="$stub:$PATH" timeout 10 display-mode menu'
            ' && test ! -e "$stub/asked"'
        )
        as_user("systemctl --user is-active --quiet display-menu-test.service")

        # On a slow machine the menu is not on the screen yet, and a key pressed before it is
        # goes elsewhere.
        def dismissed(_) -> bool:
            machine.send_key("esc")
            machine.sleep(timedelta(seconds=1))
            unit = "systemctl --user is-active --quiet display-menu-test.service"
            return machine.execute(user_cmd(unit))[0] != 0

        retry(dismissed, timeout=timedelta(minutes=1))

    with subtest("copied text outlives its app"):
        wait_user_unit("wl-clip-persist.service")
        as_user("systemd-run --user --quiet --collect --unit=copy -- $(command -v wl-copy) --foreground 'Tiếng Việt'")
        wait_as_user('[ "$(wl-paste --no-newline)" = "Tiếng Việt" ]', timeout=15)
        machine.sleep(timedelta(seconds=1))
        as_user("systemctl --user stop copy.service || true")
        machine.sleep(timedelta(seconds=1))
        assert as_user("wl-paste --no-newline") == "Tiếng Việt"

    with subtest("files and links open in the right app"):
        for kind, wanted in {
            "x-scheme-handler/mailto": "mail.desktop",
            "text/x-tex": "dev.duxlabs.edit.desktop",
            "application/x-tiled-tsx": "dev.duxlabs.edit.desktop",
            "application/x-ipynb+json": "code.desktop",
            "video/matroska": "mpv.desktop",
            "audio/vnd.wave": "org.gnome.Decibels.desktop",
        }.items():
            got = as_user(f"xdg-mime query default {shlex.quote(kind)}").strip()
            assert got == wanted, f"{kind} opens {got}"
        for kind in ["Word document.docx", "Excel workbook.xlsx", "PowerPoint presentation.pptx"]:
            as_user(f'test -w "$HOME/Templates/{kind}"')

    with subtest("light and dark reach the terminal's programs"):
        for mode in ["light", "dark"]:
            as_user(f"dms ipc call theme {mode}")
            wait_as_user(f"[ $(desktop-mode) = {mode} ]", timeout=20)
            shown = as_user(f"fastfetch --config ~/.config/fastfetch/showcase-{mode}.jsonc --logo none")
            assert "NixOS" in shown and mode.capitalize() in shown, shown

    with subtest("showcase: terminals of every shape on the wallpaper, and back"):
        focused = "niri msg --json workspaces | jq '.[] | select(.is_focused).id'"
        before = as_user(focused)
        assert not (said := as_user("showcase 2>&1")), said  # as when a window has not found its place
        windows = json.loads(as_user("niri msg --json windows"))
        mine = {w["title"]: w["layout"] for w in windows if w["app_id"] == "io.github.minhqng.showcase"}
        assert len(mine) == 6, sorted(mine)
        # On a slow machine too, every window has the size that was asked for: the capsules are
        # narrow, and none covers another.
        assert mine["Showcase: matrix"]["tile_size"][0] < 200 > mine["Showcase: sea"]["tile_size"][1], mine
        rects = [(*layout["tile_pos_in_workspace_view"], *layout["tile_size"]) for layout in mine.values()]
        for index, (x, y, w, h) in enumerate(rects):
            for a, b, c, d in rects[index + 1 :]:
                assert x + w <= a or a + c <= x or y + h <= b or b + d <= y, f"{rects} overlap"
        machine.sleep(timedelta(seconds=12))
        machine.screenshot("08-showcase")
        # A program that fails takes its window with it, and the sea would only be calm.
        still = as_user("niri msg --json windows | jq -r '.[].title | select(startswith(\"Showcase: \"))'")
        assert sorted(still.splitlines()) == sorted(mine), still
        as_user("pgrep -f '[c]ava -p'")
        as_user("showcase")  # the same command ends it
        wait_as_user("! niri msg --json windows | grep -q minhqng.showcase", timeout=20)
        wait_as_user("! pgrep -x 'rmatrix|cbonsai'", timeout=10)
        assert as_user(focused) == before

    with subtest("the kernel finds the module for the congestion control that is set"):
        assert machine.succeed("sysctl -n net.ipv4.tcp_congestion_control").strip() == "bbr"

    with subtest("no failed units"):
        print(machine.succeed("systemctl --failed --no-legend"))
        print(as_user("systemctl --user --failed --no-legend"))
        machine.succeed("test -z \"$(systemctl --failed --no-legend)\"")
        as_user("test -z \"$(systemctl --user --failed --no-legend)\"")
  '';
}
