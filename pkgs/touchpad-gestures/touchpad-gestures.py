"""touchpad-gestures: commands for the four-finger gestures that niri leaves unused.

niri 26.04 has fixed gestures: three fingers scroll through windows and workspaces, four
fingers up and down open the overview. Four fingers to the side and a four-finger tap do
nothing, and its configuration cannot bind them.

  touchpad-gestures left=COMMAND right=COMMAND tap=COMMAND

It reads the touchpad's event device next to libinput, without grabbing it. A udev rule gives
the user at the seat access to touchpads only (peripherals.nix), never to keyboards. The
kernel filters the events: while fewer than four fingers are down, which is nearly always,
it wakes this process only when a hand comes onto the pad or leaves it.
"""

import array
import collections
import ctypes
import fcntl
import glob
import os
import shlex
import socket
import struct
import subprocess
import sys
import time

EVENT = struct.Struct("llHHi")  # struct input_event: seconds, microseconds, type, code, value
EV_SYN, EV_KEY, EV_ABS, EV_MSC = 0, 1, 3, 4
DROPPED = 3  # SYN_DROPPED: this process was too slow, and events are missing
TOUCH = 0x14A  # BTN_TOUCH: any finger is down
FOUR_FINGERS, FIVE_FINGERS = 0x14F, 0x148  # BTN_TOOL_QUADTAP, BTN_TOOL_QUINTTAP
SLOT, X, Y = 0x2F, 0x35, 0x36  # ABS_MT_SLOT, ABS_MT_POSITION_X, ABS_MT_POSITION_Y

SWIPE = 15  # mm to the side that make a swipe, further than fingers drift in a tap
EACH = 5  # mm of it that every finger makes; a resting thumb or palm does not
VERTICAL = 6  # mm up or down that leave the gesture to niri's overview
TAP = 2.5  # mm a tap may drift
TAP_SECONDS = 0.3  # from the first finger down to the last one up

Finger = collections.namedtuple("Finger", "x y")


class Contact:
    """From the first finger that comes onto the pad to the last one that leaves it. It makes
    one gesture at most, so fingers that bounce or come and go one by one start no second."""

    def __init__(self, began):
        self.began = began
        self.is_over = False  # it was a gesture already, or can no longer be one
        self.had_four = False  # fingers, at some moment
        self.drift = 0.0  # mm, the furthest the four moved
        self.paths = None  # by slot, the first and the last position, while there are four

    def extend(self, slot, code, value):
        first, last = self.paths.get(slot, (Finger(None, None), Finger(None, None)))
        axis = "x" if code == X else "y"
        if getattr(first, axis) is None:
            first = first._replace(**{axis: value})
        self.paths[slot] = (first, last._replace(**{axis: value}))

    def moves(self, axis, per_mm):
        """How far each of the four fingers moved, in mm. The kernel reports changes only, so
        one that rests has no path."""
        ways = [
            (getattr(last, axis) - getattr(first, axis)) / per_mm
            for first, last in self.paths.values()
            if getattr(first, axis) is not None
        ]
        return ways + [0.0] * (4 - len(ways))

    def is_tap(self, now):
        return (
            self.had_four
            and not self.is_over
            and self.drift <= TAP
            and now - self.began <= TAP_SECONDS
        )


class Touchpad:
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDONLY | os.O_CLOEXEC)
        # A clock that nobody sets, unlike the default one.
        fcntl.ioctl(self.fd, 0x400445A0, struct.pack("i", time.CLOCK_MONOTONIC))  # EVIOCSCLOCKID
        # Positions are in device units; the kernel gives units per millimetre.
        self.per_mm = {axis: self.absolute(axis)[5] or 10 for axis in (X, Y)}
        self.follow({TOUCH, FOUR_FINGERS, FIVE_FINGERS}, EV_KEY)
        self.follow((), EV_MSC)
        self.follow((), EV_ABS)

    def absolute(self, axis):
        """struct input_absinfo: value, minimum, maximum, fuzz, flat, resolution."""
        info = array.array("i", [0] * 6)
        fcntl.ioctl(self.fd, 0x80184540 + axis, info)  # EVIOCGABS(axis)
        return info

    def follow(self, codes, kind):
        """Let the kernel deliver only these codes of an event type to this process."""
        bits = bytearray(96)  # KEY_CNT / 8
        for code in codes:
            bits[code // 8] |= 1 << code % 8
        buffer = ctypes.create_string_buffer(bytes(bits), len(bits))
        mask = struct.pack("IIQ", kind, len(bits), ctypes.addressof(buffer))
        fcntl.ioctl(self.fd, 0x40104593, mask)  # EVIOCSMASK

    def events(self):
        while True:
            try:
                data = os.read(self.fd, EVENT.size * 64)
            except OSError:  # the pad is gone, for example while the laptop wakes up
                os.close(self.fd)
                return
            for seconds, micros, kind, code, value in EVENT.iter_unpack(data):
                yield seconds + micros / 1e6, kind, code, value

    def gestures(self):
        """Yields "left", "right" and "tap" as they happen."""
        contact = Contact(0)
        contact.is_over = True  # until a hand comes onto the empty pad
        slot = 0
        for now, kind, code, value in self.events():
            if kind == EV_ABS and contact.paths is not None:
                if code == SLOT:
                    slot = value
                    continue
                contact.extend(slot, code, value)
                gesture = self.judge(contact)
                if gesture:
                    self.end(contact)
                    if gesture != "vertical":
                        yield gesture
            elif kind == EV_KEY and code == TOUCH and value:
                contact = Contact(now)
            elif kind == EV_KEY and code == TOUCH:
                if contact.is_tap(now):
                    yield "tap"
                self.end(contact)
            elif kind == EV_KEY and code == FOUR_FINGERS and value and not contact.is_over:
                contact.had_four = True
                contact.paths = {}
                self.follow({SLOT, X, Y}, EV_ABS)
                slot = self.absolute(SLOT)[0]
            elif kind == EV_KEY and code == FOUR_FINGERS:
                self.stop_following(contact)  # one finger more or less
            elif (kind == EV_KEY and code == FIVE_FINGERS) or (kind == EV_SYN and code == DROPPED):
                self.end(contact)

    def judge(self, contact):
        """The gesture that the four fingers have made so far, if any."""
        sideways = contact.moves("x", self.per_mm[X])
        across, down = sum(sideways) / 4, sum(contact.moves("y", self.per_mm[Y])) / 4
        contact.drift = max(contact.drift, abs(across), abs(down))
        if abs(down) >= VERTICAL and abs(down) > abs(across):
            return "vertical"
        if across <= -SWIPE and max(sideways) <= -EACH:
            return "left"
        if across >= SWIPE and min(sideways) >= EACH:
            return "right"
        return None

    def stop_following(self, contact):
        if contact.paths is not None:
            contact.paths = None
            self.follow((), EV_ABS)

    def end(self, contact):
        contact.is_over = True
        self.stop_following(contact)


def is_touchpad(path):
    try:
        device = os.stat(path).st_rdev
        with open(f"/run/udev/data/c{os.major(device)}:{os.minor(device)}", encoding="utf-8") as data:
            return "E:ID_INPUT_TOUCHPAD=1\n" in data
    except OSError:
        return False


def find_touchpad():
    """Waits for one that this user may read. It can be gone for a moment after a suspend, and
    a udev rule that has just been installed takes a moment to apply."""
    is_waiting = False
    while True:
        for path in sorted(glob.glob("/dev/input/event*")):
            if is_touchpad(path) and os.access(path, os.R_OK):
                return path
        if not is_waiting:
            print("touchpad-gestures: waiting for a touchpad", flush=True)
            is_waiting = True
        time.sleep(5)


def end_overview_gesture():
    """niri takes every four-finger swipe for its overview, by how far it goes up or down, so
    one to the side that climbs a little would open it as well. Closing the overview ends that,
    with the fingers still on the pad (niri's Layout::toggle_overview)."""
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as niri:
            niri.settimeout(1)
            niri.connect(os.environ["NIRI_SOCKET"])
            niri.sendall(b'{"Action":{"CloseOverview":{}}}\n')
            niri.recv(4096)
    except (OSError, KeyError) as error:
        print(f"touchpad-gestures: niri does not answer: {error!r}", file=sys.stderr)


def main():
    commands = dict(argument.split("=", 1) for argument in sys.argv[1:] if "=" in argument)
    if not commands or not commands.keys() <= {"left", "right", "tap"}:
        sys.exit("usage: touchpad-gestures [left=COMMAND] [right=COMMAND] [tap=COMMAND]")
    while True:
        path = find_touchpad()
        print(f"touchpad-gestures: reading {path}", flush=True)
        for gesture in Touchpad(path).gestures():
            if gesture != "tap":
                end_overview_gesture()
            if gesture in commands:
                # Not waited for: the next call of Popen collects the ones that have ended.
                subprocess.Popen(shlex.split(commands[gesture]), start_new_session=True)


if __name__ == "__main__":
    main()
