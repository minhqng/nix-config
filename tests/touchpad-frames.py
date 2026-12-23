"""What touchpad-gestures makes of hands on the pad: the real program, fed with the events the
kernel would send it (input_mt_sync_frame: changed positions, BTN_TOUCH, the finger count).

  touchpad-frames.py TOUCHPAD_GESTURES_SOURCE
"""

import importlib.util
import sys

spec = importlib.util.spec_from_file_location("touchpad_gestures", sys.argv[1])
gestures = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gestures)

UNITS = 31  # per millimetre


class Pad(gestures.Touchpad):
    """The kernel's side: what is down, what was sent, and the masks set by the program."""

    def __init__(self, frames):
        self.per_mm = {gestures.X: UNITS, gestures.Y: UNITS}
        self.frames = frames
        self.masks = {}
        self.sent = {}
        self.slot = self.count = 0
        self.follow({gestures.TOUCH, gestures.FOUR_FINGERS, gestures.FIVE_FINGERS}, gestures.EV_KEY)

    def follow(self, codes, kind):
        self.masks[kind] = set(codes)

    def absolute(self, axis):
        return [self.slot]

    def events(self):
        now = 100.0
        for fingers, seconds in self.frames:
            now += seconds
            sent = [e for e in self.changes(fingers) if e[1] in self.masks.get(e[0], ())]
            for event in [*sent, (gestures.EV_SYN, 0, 0)] if sent else []:
                yield (now, *event)

    def changes(self, fingers):
        for slot, place in fingers.items():
            for axis, millimetres in zip((gestures.X, gestures.Y), place, strict=True):
                value = round(millimetres * UNITS)
                if self.sent.get((slot, axis)) != value:
                    if self.slot != slot:
                        self.slot = slot
                        yield gestures.EV_ABS, gestures.SLOT, slot
                    self.sent[slot, axis] = value
                    yield gestures.EV_ABS, axis, value
        before, self.count = self.count, len(fingers)
        if bool(before) != bool(self.count):
            yield gestures.EV_KEY, gestures.TOUCH, int(self.count > 0)
        for tool, number in ((gestures.FOUR_FINGERS, 4), (gestures.FIVE_FINGERS, 5)):
            if (before == number) != (self.count == number):
                yield gestures.EV_KEY, tool, int(self.count == number)


FRAME = 0.008
UP = [({}, FRAME)]


def hand(count, across=0.0, down=0.0, resting=()):
    """Fingers side by side, moved by that much; the resting ones stay."""
    return {
        slot: (15 + 18 * slot + (0 if slot in resting else across), 40 + (0 if slot in resting else down))
        for slot in range(count)
    }


def stay(count, frames, across=0.0, down=0.0):
    return [(hand(count, across, down), FRAME)] * frames


def swipe(count, across, down, resting=()):
    return [(hand(count, across * n / 20, down * n / 20, resting), FRAME) for n in range(21)]


def one_by_one(counts, across=0.0, down=0.0):
    return [(hand(count, across, down), 0.02) for count in counts]


CASES = {
    "four fingers to the left": (swipe(4, -40, 0) + UP, ["left"]),
    "to the right, climbing 30 degrees": (swipe(4, 35, -20) + UP, ["right"]),
    "too short": (swipe(4, 12, 0) + UP, []),
    "two in a row": ((swipe(4, -30, 0) + UP) * 2, ["left", "left"]),
    "up belongs to niri": (swipe(4, 2, -40) + UP, []),
    "a tap": (stay(4, 10) + UP, ["tap"]),
    "a tap, one finger after the other": (one_by_one([1, 2, 3, 4, 3, 2, 1, 0]), ["tap"]),
    "four fingers resting": (stay(4, 60) + UP, []),
    "five fingers at once": (stay(5, 8) + UP, []),
    "five, one after the other": (one_by_one([1, 2, 3, 4, 5, 4, 3, 2, 1, 0]), []),
    "a finger that bounces after a swipe up": (
        swipe(4, 0, -30) + one_by_one([3, 4, 3, 0], 0, -30),
        [],
    ),
    "a finger that bounces long after a swipe": (
        swipe(4, -30, 0) + stay(4, 60, -30) + one_by_one([3, 4, 0], -30),
        ["left"],
    ),
    "a finger that bounces before a swipe": (one_by_one([3, 4, 3]) + swipe(4, 30, 0) + UP, ["right"]),
    "three fingers": (swipe(3, 50, 0) + UP, []),
    "three fingers and a resting thumb": (swipe(4, 60, 0, resting=(3,)) + UP, []),
    "two fingers scrolling between two palms": (swipe(4, 70, 0, resting=(0, 3)) + UP, []),
    "three fingers, brushed by the fourth": (
        swipe(3, 20, 0) + stay(4, 2, 20) + stay(3, 20, 20) + UP,
        [],
    ),
}

wrong = 0
for name, (frames, wanted) in CASES.items():
    got = list(Pad(frames).gestures())
    if got != wanted:
        wrong += 1
        print(f"{name}: expected {wanted}, got {got}")
if wrong:
    sys.exit(f"{wrong} of {len(CASES)} gestures were misread")
print(f"{len(CASES)} gestures read correctly")
