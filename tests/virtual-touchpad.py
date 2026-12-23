"""A touchpad for the VM tests: a uinput device with this laptop's size, moved by commands.

  virtual-touchpad.py FIFO

creates the device and then plays each line written to FIFO:
  swipe FINGERS ACROSS DOWN   that many fingers together, in millimetres
  tap FINGERS                 a short touch
udev, libinput and touchpad-gestures see it as they see the built-in one.
"""

import fcntl
import os
import struct
import sys
import time

EVENT = struct.Struct("llHHi")
EV_SYN, EV_KEY, EV_ABS = 0, 1, 3
BTN_LEFT, BTN_TOUCH = 0x110, 0x14A
TOOLS = {1: 0x145, 2: 0x14D, 3: 0x14E, 4: 0x14F, 5: 0x148}  # BTN_TOOL_FINGER, DOUBLETAP, ...
ABS_X, ABS_Y, SLOT, MT_X, MT_Y, TRACKING_ID = 0x00, 0x01, 0x2F, 0x35, 0x36, 0x39
UNITS = 31  # per millimetre
WIDTH, HEIGHT = 114 * UNITS, 78 * UNITS

SET_EVBIT, SET_KEYBIT, SET_ABSBIT, SET_PROPBIT = 0x40045564, 0x40045565, 0x40045567, 0x4004556E
DEV_CREATE, DEV_SETUP, ABS_SETUP = 0x5501, 0x405C5503, 0x401C5504


class Touchpad:
    def __init__(self):
        self.fd = os.open("/dev/uinput", os.O_WRONLY)
        self.touch = 0
        for kind in (EV_KEY, EV_ABS):
            fcntl.ioctl(self.fd, SET_EVBIT, kind)
        for code in (BTN_LEFT, BTN_TOUCH, *TOOLS.values()):
            fcntl.ioctl(self.fd, SET_KEYBIT, code)
        for prop in (0, 2):  # INPUT_PROP_POINTER, INPUT_PROP_BUTTONPAD
            fcntl.ioctl(self.fd, SET_PROPBIT, prop)
        for axis, largest, units in (
            (ABS_X, WIDTH, UNITS),
            (ABS_Y, HEIGHT, UNITS),
            (SLOT, 4, 0),
            (MT_X, WIDTH, UNITS),
            (MT_Y, HEIGHT, UNITS),
            (TRACKING_ID, 65535, 0),
        ):
            fcntl.ioctl(self.fd, SET_ABSBIT, axis)
            info = struct.pack("Hxxiiiiii", axis, 0, 0, largest, 0, 0, units)
            fcntl.ioctl(self.fd, ABS_SETUP, info)
        setup = struct.pack("HHHH80sI", 0x18, 0x04F3, 0x320F, 1, b"Virtual Touchpad", 0)
        fcntl.ioctl(self.fd, DEV_SETUP, setup)
        fcntl.ioctl(self.fd, DEV_CREATE)

    def send(self, *events):
        for kind, code, value in (*events, (EV_SYN, 0, 0)):
            os.write(self.fd, EVENT.pack(0, 0, kind, code, value))

    def place(self, x, y):
        """Fingers side by side, 18 mm apart, the first one at x, y (in units)."""
        events = []
        for slot in range(self.fingers):
            events += [
                (EV_ABS, SLOT, slot),
                (EV_ABS, MT_X, int(x) + slot * 18 * UNITS),
                (EV_ABS, MT_Y, int(y)),
            ]
        return [*events, (EV_ABS, ABS_X, int(x)), (EV_ABS, ABS_Y, int(y))]

    def down(self, fingers, x, y):
        self.fingers = fingers
        events = []
        for slot in range(fingers):
            self.touch += 1
            events += [(EV_ABS, SLOT, slot), (EV_ABS, TRACKING_ID, self.touch)]
        keys = [(EV_KEY, BTN_TOUCH, 1), (EV_KEY, TOOLS[fingers], 1)]
        self.send(*events, *self.place(x, y), *keys)

    def up(self):
        events = []
        for slot in range(self.fingers):
            events += [(EV_ABS, SLOT, slot), (EV_ABS, TRACKING_ID, -1)]
        self.send(*events, (EV_KEY, BTN_TOUCH, 0), (EV_KEY, TOOLS[self.fingers], 0))

    def swipe(self, fingers, across, down):
        x, y = (WIDTH - (fingers - 1) * 18 * UNITS) / 2, HEIGHT / 2
        x, y = x - across * UNITS / 2, y - down * UNITS / 2
        self.down(fingers, x, y)
        steps = 30
        for step in range(1, steps + 1):
            time.sleep(0.01)
            self.send(
                *self.place(x + across * UNITS * step / steps, y + down * UNITS * step / steps)
            )
        time.sleep(0.03)
        self.up()

    def tap(self, fingers):
        self.down(fingers, 20 * UNITS, HEIGHT / 2)
        time.sleep(0.06)
        self.up()


def main():
    fifo = sys.argv[1]
    if not os.path.exists(fifo):
        os.mkfifo(fifo)
    touchpad = Touchpad()
    while True:
        with open(fifo, encoding="utf-8") as commands:
            for line in commands:
                name, *numbers = line.split()
                getattr(touchpad, name)(*map(int, numbers))


if __name__ == "__main__":
    main()
