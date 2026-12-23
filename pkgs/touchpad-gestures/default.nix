{ pythonProgram }:

pythonProgram {
  name = "touchpad-gestures";
  src = ./touchpad-gestures.py;
  description = "Commands for the four-finger touchpad gestures that niri leaves unused";
}
