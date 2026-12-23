{ pythonProgram }:

# `dms` (for the scratchpad) comes from the session PATH, as in display-mode: its IPC must
# match the running shell.
pythonProgram {
  name = "window-snap";
  src = ./window-snap.py;
  description = "Window keys as on Windows and GNOME (halves, fill, hide, arrange) for niri";
}
