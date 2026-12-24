"""The showcase without a screen: its arrangement on this laptop's displays and others, how it opens
on them, that every window has a program and the shapes in niri.kdl a window, and what it draws
itself.

  showcase-windows.py SHOWCASE_SOURCE NIRI_KDL SHOWCASE_PROGRAM
"""

import fcntl
import importlib.util
import io
import itertools
import math
import os
import pty
import re
import select
import struct
import sys
import tempfile
import termios
import time
import types

source, rules, program = sys.argv[1:]
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
os.environ.setdefault("SHOWCASE_COMMAND", "showcase")
os.environ.setdefault("SHOWCASE_SHARE", "/nowhere")
spec = importlib.util.spec_from_file_location("showcase", source)
showcase = importlib.util.module_from_spec(spec)
spec.loader.exec_module(showcase)

# Without the bar, and how many windows there have to be.
SCREENS = {
    "the panel": (2048, 1239, 6),
    "the ultrawide monitor": (3440, 1399, 8),
    "full HD": (1920, 1039, 6),
    "a small ultrawide monitor": (2560, 1039, 8),
    "a bar at the side": (2007, 1280, 6),
    "a small screen": (1280, 759, 4),
}


def check_arrangement(name, area, wanted, mirror):
    places, _ = showcase.arrange(area, mirror)
    assert len(places) == wanted, f"{name}: {sorted(places)}"
    for tile, (x, y, w, h) in places.items():
        inside = area.x <= x and area.y <= y and x + w <= area.x + area.w and y + h <= area.y + area.h
        assert inside, f"{name}: {tile} leaves the screen: {x, y, w, h}"
        assert w >= 143 and h >= 130, f"{name}: no terminal can be as small as {tile}: {w, h}"
    for (one, a), (other, b) in itertools.combinations(places.items(), 2):
        between = max(a.x - b.x - b.w, b.x - a.x - a.w, a.y - b.y - b.h, b.y - a.y - a.h)
        assert between >= 8, f"{name}: {one} and {other} are {between} pixels apart"
    covered = sum(w * h for _, _, w, h in places.values()) / (area.w * area.h)
    assert covered < 0.72, f"{name}: hardly anything is left of the wallpaper ({covered:.0%} covered)"


for (screen, (width, height, wanted)), mirror in itertools.product(SCREENS.items(), (False, True)):
    check_arrangement(f"{screen}{', mirrored' if mirror else ''}", showcase.Rect(0, 41, width, height), wanted, mirror)


class Niri:
    """As much of niri as the opening asks for: a screen with a bar at the top, sizes in whole device
    pixels, and no terminal smaller than Ghostty allows."""

    def __init__(self, width, height, scale, bar, frame=0.0):
        self.logical, self.scale, self.bar, self.windows = {"width": width, "height": height}, scale, bar, {}
        self.frame = frame  # how long it draws before it handles what was asked meanwhile

    def open(self, name, *_):
        layout = {"tile_size": [804, 604], "tile_pos_in_workspace_view": [0, self.bar]}
        self.windows[name] = {"id": name, "app_id": showcase.APP, "title": f"Showcase: {name}", "workspace_id": 1, "layout": layout}

    def whole(self, size):
        return math.floor(size * self.scale + 0.5) / self.scale

    def __call__(self, request):
        time.sleep(self.frame)
        if request == "Windows":
            return list(self.windows.values())
        if request == "Workspaces":
            return [{"id": i, "idx": i, "output": "screen", "is_focused": i == 2, "is_active": i == 2} for i in (1, 2)]
        if request == "FocusedOutput":
            return {"name": "screen", "logical": self.logical}
        ((action, wanted),) = request["Action"].items()
        layout = self.windows.get(wanted.get("id"), {}).get("layout")
        frame = 2 * self.whole(showcase.FRAME)
        if action == "CloseWindow":
            del self.windows[wanted["id"]]
        elif action == "MoveWindowToWorkspace":
            self.windows[wanted["window_id"]]["workspace_id"] = wanted["reference"]["Id"]
        elif action == "SetWindowWidth":
            layout["tile_size"] = [self.whole(max(139, wanted["change"]["SetFixed"])) + frame, layout["tile_size"][1]]
        elif action == "SetWindowHeight":
            layout["tile_size"] = [layout["tile_size"][0], self.whole(max(126, wanted["change"]["SetFixed"])) + frame]
        elif action == "MoveFloatingWindow":
            place = []
            for change, start, room in ((wanted["x"], 0, self.logical["width"]), (wanted["y"], self.bar, self.logical["height"] - self.bar)):
                place.append(start + (change["SetFixed"] if "SetFixed" in change else room * change["SetProportion"] / 100))
            layout["tile_pos_in_workspace_view"] = place
        return None


SIZES = [(2048, 1280), (3440, 1440), (1920, 1080), (2560, 1080), (1706, 1066), (1536, 864), (1280, 720)]
OPENINGS = [(*size, scale, bar, 0.0) for size, scale, bar in itertools.product(SIZES, (1, 1.2, 1.25, 1.5, 2), (0, 41, 60))]
for width, height, scale, bar, frame in [*OPENINGS, (1920, 1200, 1, 41, 0.07)]:
    screen = f"{width}x{height} at {scale}, bar {bar}, {frame} s for a frame"
    showcase.niri = niri = Niri(width, height, scale, bar, frame)
    showcase.terminal = niri.open
    showcase.sys = types.SimpleNamespace(stderr=io.StringIO(), exit=sys.exit)
    begin = time.monotonic()
    showcase.open_showcase(False)
    assert not (said := showcase.sys.stderr.getvalue()) and time.monotonic() - begin < 1, f"{screen}: {said or 'waits'}"
    assert len(niri.windows) >= 4 and {w["workspace_id"] for w in niri.windows.values()} == {2}, f"{screen}: {niri.windows}"
    for window in niri.windows.values():
        (x, y), (w, h) = window["layout"]["tile_pos_in_workspace_view"], window["layout"]["tile_size"]
        assert 0 <= x and bar <= y and x + w <= width and y + h <= height, f"{screen}: {window} leaves the screen"
showcase.sys = sys

with open(rules, encoding="utf-8") as file:
    text = file.read()
section = text[text.index("// The showcase (Super+Alt+F): terminals of every shape") :]
assert showcase.APP.replace(".", r"\.") in section, "niri.kdl floats another app id"
assert int(re.search(r"width (\d+)", section)[1]) == showcase.FRAME, "the frame's width differs from niri.kdl"
shaped = set(re.findall(r"\w+", " ".join(re.findall(r"\^Showcase: ([^$]+)\$", section))))
tiles = set(showcase.PANEL[1]) | set(showcase.ULTRAWIDE[1])
assert shaped <= tiles, f"niri.kdl shapes windows that do not exist: {shaped - tiles}"


def watch(tile, seconds=2.5, rows=24, columns=48):
    """What a window's program writes in its first seconds."""
    os.makedirs(showcase.RUN, exist_ok=True)
    with open(showcase.SPACES, "w", encoding="utf-8"):
        pass
    child, terminal = pty.fork()
    if child == 0:
        os.execv(program, [program, "tile", tile])
    fcntl.ioctl(terminal, termios.TIOCSWINSZ, struct.pack("HHHH", rows, columns, columns * 8, rows * 17))
    with open(showcase.START, "w", encoding="utf-8"):
        pass
    written, deadline = b"", time.monotonic() + seconds
    while time.monotonic() < deadline:
        if select.select([terminal], [], [], 0.1)[0]:
            try:
                written += os.read(terminal, 65536)
            except OSError:
                break
    ended, _ = os.waitpid(child, os.WNOHANG)
    assert not ended and b"Traceback" not in written, f"{tile}: {written.decode(errors='replace')[-800:]}"
    os.close(terminal)
    return written.decode(errors="replace")


assert "▅" in (drawn := watch("sea")) and drawn.count("\033[H") > 20, "the sea stands still"
for tile in sorted(tiles - {"sea", "fetch", "monitor"}):  # the last two need more than a terminal
    assert len(watch(tile, 1.5)) > 200, f"{tile} shows nothing"
print(f"showcase: {2 * len(SCREENS)} arrangements, {len(OPENINGS) + 1} openings, {len(tiles)} programs, shapes for {len(shaped)}")
