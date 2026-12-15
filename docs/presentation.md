# Presentations and external displays

## Quick reference

| Situation | Do |
|---|---|
| Plug in HDMI / USB-C | niri enables the display at its preferred (native) mode, extended to the right |
| Same picture on the projector and the laptop | `Super+P` → **Mirror** |
| Slides with presenter view | `Super+P` → **Extend**, then start the slideshow on the external display (ONLYOFFICE, Google Slides and PowerPoint Online support presenter view) |
| Only the projector (lid open or closed) | `Super+P` → **External display only** |
| Back to normal | `Super+P` → **Extend** (or unplug) |
| Turn all screens off for a moment | `Super+Shift+P` (any input wakes them) |
| Saved arrangements (desk, meeting room) | Dux Settings → Displays → profiles; `Super+Ctrl+P` cycles them |

The same modes are in the launcher ("Display mode: …") and on the command line:
`display-mode mirror|extend|external|internal|status [--output HDMI-A-1]`.

## How mirroring works

niri has no built-in "duplicate displays" mode, and GNOME-style cloning would force both
displays to a common low resolution. `display-mode mirror` keeps **each display at its own
native resolution and refresh rate**:

1. Both outputs are switched on at their configured modes.
2. The external output is moved away from the panel (not adjacent), so the pointer cannot
   wander onto it and windows stay on the panel.
3. `wl-mirror` runs as a transient user service (`display-mode-mirror.service`), full screen
   on the external output, showing the panel through the screencopy protocol: scaled to fit
   with the aspect ratio preserved, with the pointer visible. If it exits (it does when an
   output disappears or the capture fails), systemd restarts it, twice at most within
   30 s, and Do Not Disturb stays on meanwhile. If it stays down, the guard
   (`display-mode-guard.service`) switches to Extend and says so, instead of leaving the projector parked out of reach with nothing on it. If the
   mirror cannot start at all, the external display returns to where it was.

Display changes never run alongside each other: a mode chosen while another change (or the
guard's restore after an unplug) is still running waits for it to finish.

Everything you do on the panel, including full-screen apps, video and slides, appears on the
projector. Notifications do not: the mirror holds Dux's **Do Not Disturb** while it runs, so
popups stay out of both screens and collect in the notification centre (critical ones,
such as a battery warning, still show). Do Not Disturb you had turned on until further
notice stays as you left it; one with an end time stays on while mirroring and keeps its
end time; otherwise it turns off when the mirror stops. Whatever you change while mirroring
is yours: the mirror stops managing Do Not Disturb. It holds it a few minutes at a time and
renews it, so it also ends by itself if the session ends while mirroring (a crash, a power
loss); at the next sign-in `display-mode-settle.service` puts back your own end time. A Dux
Shell restart while mirroring keeps the hold. For the same reason there is no "Mirroring
displays" notification: both screens show the result.

Why this is needed: wl-mirror copies the panel through screencopy, which niri treats as a
screen capture rather than a screencast. The popups' `block-out-from "screencast"` rule does
not apply to it, and Dux's automatic Do Not Disturb for screen sharing does not see it.
`Extend`, `External` and `Internal` stop the mirror and restore the external display's
previous position. Changes are transient: they never edit the layout that Dux
Settings saves, and a reboot returns to the saved layout.

**Unplugging during a presentation is safe:** while mirroring or in external-only mode, a
small guard service (`display-mode-guard`) watches the external display. If it disappears,
the mirror stops, the laptop panel turns back on within two seconds, and the display gets
its normal position the next time it is connected.

**Aspect ratio:** the panel is 16:10. On a 16:9 projector the mirror shows thin black bars
left and right rather than distorting or cropping. For pixel-exact slides at the projector's
resolution use **Extend** or **External display only**.

## Audio over HDMI / DisplayPort

The display's audio output appears in the control centre's audio device list once the
display is connected; select it there (or in Volume Control).

## Troubleshooting

| Symptom | Check |
|---|---|
| Nothing happens on `Super+P` | `display-mode status` lists outputs; the menu only appears when an external display is connected |
| Mirror is black | `systemctl --user status display-mode-mirror`; DRM-protected video (some streaming sites) is blanked by design in captures |
| External display not detected | Replug; `niri msg outputs`; for USB-C docks, `boltctl list` (Thunderbolt authorization) |
| Wrong resolution or scale | Dux Settings → Displays (choose mode and scale; saved to `~/.config/niri/dms/outputs.kdl`) |
| Laptop panel still off after unplugging | Should not happen (the guard restores it); run `display-mode internal` |

## Verified vs. hardware-dependent

The VM test (tests/desktop.nix) proves that:
- wl-mirror captures and shows a niri output in the real session;
- `external` and `extend` start and stop the guard;
- the guard exits when its display is gone, stays through a mirror's restarts, and exits
  once systemd stops restarting it;
- display changes wait for each other;
- the mirror unit's hooks hold, renew and release Do Not Disturb. An indefinite one is
  left alone, a timed one is restored, a lease survives a shell that is not answering, and
  the next session start settles a lease left behind.

The VM has a single virtual output and no eDP panel, so `display-mode mirror` itself (its
start and its rollback), the full two-display mirror, physical hot-plug, the projector's
EDID modes, HDMI audio and i915 at 3072×1920 + 1080p need the hardware checklist in
[validation.md](validation.md).
