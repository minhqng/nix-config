"""showcase: terminals of every shape, arranged on the wallpaper. Run it again to end it.

  showcase [--mirror]   open, or close if it is open
  showcase open, close  only the one or the other
  showcase shot         open if needed, and save a screenshot once everything has started
  showcase tile NAME    (what runs inside each window)

A block of windows on the left and a band below: the rest of the wallpaper stays free on the
right, or on the left with --mirror. The shapes (capsules, leaves, a bowl) are window rules of
niri (niri.kdl); each window is an ordinary terminal with one program in it.
"""

import argparse
import collections
import concurrent.futures
import contextlib
import fcntl
import json
import math
import os
import re
import signal
import socket
import struct
import subprocess
import sys
import termios
import time

SHARE = os.environ["SHOWCASE_SHARE"]  # the palette and other files (default.nix)
SELF = os.environ["SHOWCASE_COMMAND"]  # this program, as the windows start it
RUN = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "showcase")
START = os.path.join(RUN, "start")  # there once every window has its place
SPACES = os.path.join(RUN, "workspaces")  # where it was opened from, and its own; there while it is open
APP = "io.github.minhqng.showcase"  # one app for the bar; niri.kdl gives its windows their shapes
FRAME = 2  # pixels, which niri adds around each of them (niri.kdl)
SMALLEST = 143, 130  # a window of Ghostty 1.4, whatever its type, with the frame

Rect = collections.namedtuple("Rect", "x y w h")
Tile = collections.namedtuple("Tile", "x y w h font padding")

# Drawn for a screen of this size without the bar, and scaled to the real one. The gaps are 18
# and the margins 28 throughout. The capsules are wide enough to remain larger than SMALLEST on a
# full HD screen.
PANEL = (2048, 1239), {
    "matrix": Tile(28, 28, 172, 1009, 8, 0),
    "fetch": Tile(218, 28, 860, 500, 9.3, 26),
    "monitor": Tile(218, 546, 560, 491, 7.5, 16),
    "bonsai": Tile(796, 546, 282, 491, 7.5, 14),
    "sea": Tile(28, 1055, 1050, 156, 5, 0),
    "aquarium": Tile(1096, 951, 924, 260, 6.4, 8),
}
ULTRAWIDE = (3440, 1399), {
    "matrix": Tile(28, 28, 193, 1075, 9, 0),
    "fetch": Tile(239, 28, 940, 520, 10, 28),
    "monitor": Tile(239, 566, 600, 537, 7.8, 18),
    "bonsai": Tile(857, 566, 322, 537, 8.2, 16),
    "code": Tile(1197, 28, 660, 520, 9.4, 24),
    "pipes": Tile(1197, 566, 660, 537, 9, 12),
    "sea": Tile(28, 1121, 1151, 250, 7, 0),
    "aquarium": Tile(1197, 1121, 1180, 250, 6.8, 10),
}


# --- niri ---------------------------------------------------------------------------------------


def niri(request):
    """One request on niri's IPC socket, one JSON line each way."""
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        # niri answers between two frames. Drawing in software it once took nine seconds to close six
        # windows, and a closing that gives up does not go back to the workspace it came from.
        connection.settimeout(30)
        connection.connect(os.environ["NIRI_SOCKET"])
        with connection.makefile("rw", encoding="utf-8") as stream:
            stream.write(json.dumps(request) + "\n")
            stream.flush()
            reply = json.loads(stream.readline())
    if "Err" in reply:
        raise RuntimeError(f"niri: {reply['Err']} (request: {request})")
    reply = reply["Ok"]
    return reply[request] if isinstance(request, str) else reply


def action(name, **arguments):
    return {"Action": {name: arguments}}


def act(name, **arguments):
    niri(action(name, **arguments))


def all_at_once(requests):
    """niri handles requests between two frames, and on a slow machine a frame takes long."""
    with concurrent.futures.ThreadPoolExecutor(32) as pool:
        list(pool.map(niri, requests))


def open_windows():
    names = ((w, re.match(r"Showcase: (\w+)", w["title"] or "")) for w in niri("Windows") if w["app_id"] == APP)
    return {found[1]: window for window, found in names if found}


# --- opening and closing ------------------------------------------------------------------------


def arrange(area, mirror):
    """Every window's place and size on this screen, and the scale of its type. A very small
    screen gets fewer of them."""
    (width, height), tiles = PANEL if area.w < 2 * area.h else ULTRAWIDE
    scale = min(area.w / width, area.h / height)
    places = {}
    for name, tile in tiles.items():
        x, y, w, h = (round(value * scale) for value in tile[:4])
        if w >= SMALLEST[0] and h >= SMALLEST[1]:
            places[name] = Rect(area.x + (area.w - x - w if mirror else x), area.y + y, w, h)
    return places, scale


def usable_area(window_id):
    """The screen without the bar: niri does not report it, but moves a floating window to its
    corner and to its middle."""

    def position(percent):
        change = {"SetProportion": float(percent)}
        act("MoveFloatingWindow", id=window_id, x=change, y=change)
        return next(w for w in niri("Windows") if w["id"] == window_id)["layout"]["tile_pos_in_workspace_view"]

    (left, top), (middle_x, middle_y) = position(0), position(50)
    return Rect(*map(round, (left, top, 2 * (middle_x - left), 2 * (middle_y - top))))


def is_there(window, rect):
    """(With a scale like 125 % niri rounds the frame and the place.)"""
    layout = window["layout"]
    return all(abs(a - b) < 2 for a, b in zip((*layout["tile_pos_in_workspace_view"], *layout["tile_size"]), rect))


def on_its_way(window, rect, area):
    """niri counts positions from where the usable area begins."""
    x, y = {"SetFixed": float(rect.x - area.x)}, {"SetFixed": float(rect.y - area.y)}
    return [
        action("SetWindowWidth", id=window["id"], change={"SetFixed": rect.w - 2 * FRAME}),
        action("SetWindowHeight", id=window["id"], change={"SetFixed": rect.h - 2 * FRAME}),
        action("MoveFloatingWindow", id=window["id"], x=x, y=y),
    ]


def terminal(name, tile, scale):
    """The everyday terminal with other type and margins, in a process of its own: the size of the
    type cannot differ within one. Without the cursor's trail, which would draw without pause."""
    options = {
        "gtk-single-instance": "false",
        "class": APP,
        "title": f"Showcase: {name}",
        "custom-shader": "",
        "font-size": f"{tile.font * scale:.2f}",
        "window-padding-x": round(tile.padding * scale),
        "window-padding-y": round(tile.padding * scale),
        "window-decoration": "none",
        "resize-overlay": "never",
        "confirm-close-surface": "false",
    }
    command = ["ghostty", *(f"--{key}={value}" for key, value in options.items()), "-e", SELF, "tile", name]
    subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def open_showcase(mirror):
    """Everything or nothing: whatever cuts the opening off, nothing of it stays."""
    os.makedirs(RUN, mode=0o700, exist_ok=True)
    with contextlib.suppress(OSError):
        os.unlink(START)
    for number in (signal.SIGHUP, signal.SIGTERM):
        signal.signal(number, lambda *_: sys.exit(1))
    try:
        screen, spaces = niri("FocusedOutput"), niri("Workspaces")
        before = next((w["id"] for w in spaces if w["is_focused"]), None)
        empty = max((w for w in spaces if w["output"] == screen["name"]), key=lambda w: w["idx"])["id"]
        with open(SPACES, "w", encoding="utf-8") as file:
            json.dump([before, empty], file)
        act("FocusWorkspace", reference={"Id": empty})
        logical = screen["logical"]
        area = Rect(0, 0, logical["width"], logical["height"])
        places, scale = arrange(area, mirror)
        for name in places:
            terminal(name, (PANEL if area.w < 2 * area.h else ULTRAWIDE)[1][name], scale)
        put_in_place(set(places), mirror, empty)
    except BaseException:
        close_showcase()
        raise


def look_at(windows):
    act("FocusWindow", id=windows.get("fetch", next(iter(windows.values())))["id"])


def put_in_place(missing, mirror, workspace):
    """Send each window to its place until it is there in the right size: for its first moments
    libadwaita allows none smaller than 360 by 200, and niri respects that. A window opens where
    the focus is, which may be elsewhere by then."""
    area, deadline = None, time.monotonic() + 40
    while missing and time.monotonic() < deadline:
        requests = []
        for name, window in open_windows().items():
            if area is None:
                area = usable_area(window["id"])
                places, _ = arrange(area, mirror)
                if not places:  # niri ignores all this once the screen is locked
                    sys.exit("showcase: no room for it")
            if name not in places:  # the bar takes the room this one would have needed
                requests.append(action("CloseWindow", id=window["id"]))
                missing.discard(name)
                continue
            if window["workspace_id"] != workspace:
                requests.append(action("MoveWindowToWorkspace", window_id=window["id"], reference={"Id": workspace}, focus=False))
            if is_there(window, places[name]):
                missing.discard(name)
            elif name in missing:
                requests += on_its_way(window, places[name], area)
        all_at_once(requests)
        time.sleep(0.03)
    windows = open_windows()
    if not windows:
        sys.exit("showcase: the terminals did not open")
    if missing:
        print("showcase: not in their places:", ", ".join(sorted(missing)), file=sys.stderr)
    if any(w["id"] == workspace and w["is_focused"] for w in niri("Workspaces")):
        look_at(windows)  # unless the owner has gone elsewhere
    with open(START, "w", encoding="utf-8"):
        pass


def close_showcase():
    all_at_once([action("CloseWindow", id=w["id"]) for w in niri("Windows") if w["app_id"] == APP])
    with contextlib.suppress(OSError, ValueError):
        with open(SPACES, encoding="utf-8") as file:
            before, mine = json.load(file)
        spaces = {w["id"]: w for w in niri("Workspaces")}
        here = next((i for i, w in spaces.items() if w["is_focused"]), None)
        if before in spaces and before != mine and spaces.get(mine, {}).get("is_active"):
            act("FocusWorkspace", reference={"Id": before})  # back to what this monitor showed
            if here not in (mine, None):  # but the owner is at another monitor
                act("FocusWorkspace", reference={"Id": here})
        os.unlink(SPACES)


@contextlib.contextmanager
def alone(wait):
    """One opening or closing at a time. A key pressed again while the windows still open does
    nothing."""
    with open(RUN + ".lock", "w", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | (0 if wait else fcntl.LOCK_NB))
        yield


# --- inside the windows --------------------------------------------------------------------------


def mode():
    return subprocess.run(["desktop-mode"], capture_output=True, text=True, check=True).stdout.strip()


def palette():
    with open(os.path.join(SHARE, "palette.json"), encoding="utf-8") as file:
        return json.load(file)[mode()]


def ink(colour, behind=False):
    return "\033[{}8;2;{};{};{}m".format(4 if behind else 3, *bytes.fromhex(colour[1:]))


def canvas():
    """The window's rows, columns, and width and height in pixels."""
    return struct.unpack("HHHH", fcntl.ioctl(1, termios.TIOCGWINSZ, b"\0" * 8))


def blend(one, other, part):
    pairs = zip(bytes.fromhex(one[1:]), bytes.fromhex(other[1:]))
    return "#" + "".join(f"{round(a + (b - a) * part):02x}" for a, b in pairs)


# --- the sea -------------------------------------------------------------------------------------

CREST = [1 - 2 * math.sin(math.pi * i / 1024) ** 0.72 for i in range(1024)]  # pointed above, round below


def listen():
    """What is playing, as cava hears it, whenever it is asked: 48 levels from 0 to 1, the low
    notes in the middle."""
    cava = subprocess.Popen(  # which ends with this program, however that ends
        ["setpriv", "--pdeathsig", "KILL", "cava", "-p", os.path.join(SHARE, "cava.conf")],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    )  # fmt: skip
    pipe, rest, levels = cava.stdout.fileno(), b"", [0.0] * 48
    os.set_blocking(pipe, False)
    while True:
        with contextlib.suppress(OSError, ValueError):
            *lines, rest = (rest + os.read(pipe, 65536)).split(b"\n")
            if lines:
                levels = [int(level) / 100 for level in lines[-1].split(b";") if level] or levels
        yield levels


def spread(levels, columns):
    """One level for each column, without corners between those of cava."""
    result, last = [], len(levels) - 1
    for x in range(columns):
        at = x / (columns - 1) * last
        i = min(int(at), last - 1)
        part = (at - i) ** 2 * (3 - 2 * (at - i))
        result.append(levels[i] + (levels[i + 1] - levels[i]) * part)
    return result


class Waves:
    """One of the four rows of waves, 0 being the farthest. A character can be filled by eighths, so
    heights are counted in those."""

    def __init__(self, number, crest, deep, foam, rows, columns):
        self.high, self.number, near = rows * 8, number, number / 3
        self.stand, self.tall = (0.60 - 0.43 * near) * self.high, (0.13 - 0.035 * near) * self.high
        self.gain, self.speed = (0.44 - 0.16 * near) * self.high, 35 + 50 * near
        self.places = [x / (columns - 1) * (3.5 + 0.9 * number) * 1024 for x in range(columns)]
        self.ripples = [x / (columns - 1) * (17 + 4 * number) for x in range(columns)]
        self.foam, self.shades = ink(foam), []  # the water's colour by its depth below the crest
        for depth in range(self.high):
            water = blend(crest, deep, min(1, depth / self.high / 0.42))
            self.shades.append(ink(blend(foam, water, depth / 3) if depth < 3 else water, behind=True))

    def heights(self, now, music):
        shift, turn, small = now * self.speed + 317 * self.number, now * (0.9 + 0.2 * self.number), 0.035 * self.high
        return [
            int(min(self.high - 3, max(0, self.stand + self.tall * CREST[int(place + shift) & 1023] + small * math.sin(ripple - turn) + self.gain * level)))
            for place, ripple, level in zip(self.places, self.ripples, music)
        ]


def surface(waves, rows, columns):
    """The sea as text, `waves` being heights, shades and foam from the nearest to the farthest."""
    clear, blocks, picture = "\033[49m", " ▁▂▃▄▅▆▇", []
    for bottom in range(8 * rows - 8, -8, -8):
        before = None
        for x in range(columns):
            look, glyph, crest = clear, " ", ""
            for heights, shades, foam in waves:
                fill = heights[x] - bottom
                if fill >= 8:  # nothing shows through this one
                    look = crest + shades[fill - 8]
                    break
                if fill > 0 and not crest:
                    glyph, crest = blocks[fill], foam
                    look = crest + clear
            if look != before:
                picture.append(look)
                before = look
            picture.append(glyph)
        picture.append("\r\n" if bottom else clear)
    return "".join(picture)


def sea():
    """Rows of waves behind each other, the far ones in the evening light. Music raises them and
    throws up drops; in silence they roll on, lower."""
    c, (rows, columns, _, _) = palette(), canvas()
    wood, gold, green, jade, dark = (c[role] for role in ("champagneContainer", "champagne", "jadeContainer", "jade", "background"))
    waves = [Waves(i, *colours, rows, columns) for i, colours in enumerate((
        (blend(wood, gold, 0.25), wood, blend(wood, gold, 0.7)),
        (blend(green, dark, 0.3), blend(green, dark, 0.6), blend(green, jade, 0.45)),
        (blend(green, jade, 0.22), blend(green, dark, 0.25), blend(green, jade, 0.85)),
        (blend(green, jade, 0.6), blend(green, jade, 0.15), c["onJadeContainer"]),
    ))]  # fmt: skip
    drops = [[0.0, 0.0] for _ in range(columns // 6)]  # how high above the water, how fast they fall
    looks = [ink(gold) + "∙", ink(c["onJadeContainer"]) + "•", ink(c["onJadeContainer"]) + "∙"]
    for levels in listen():
        now, music = time.monotonic(), spread(levels, columns)
        heights = [wave.heights(now, music) for wave in waves]
        picture = "\033[H" + surface([(h, w.shades, w.foam) for h, w in zip(heights, waves)][::-1], rows, columns)
        for i, drop in enumerate(drops):
            x = 6 * i + 3
            push = music[x] * (0.7 + 0.6 * math.sin(i * 12.99) ** 2)
            drop[:] = (push, 0) if push > drop[0] else (drop[0] - drop[1], drop[1] + 0.0045)
            row = rows - int(max(h[x] for h in heights) / 8 + 0.6 + drop[0] * rows * 0.34)
            if drop[0] > 0.1 and row > 0:
                picture += f"\033[{row};{x + 1}H{looks[i % 3]}"
        os.write(1, picture.encode())
        time.sleep(max(0, now + 0.05 - time.monotonic()))


# --- programs from elsewhere ----------------------------------------------------------------------

# Trees that nearly fill the leaf and still show their wood: the best of some thousand seeds.
TREES = "1436 3391 3813 683 771 3554 208 3625 3407 2341 2991 1376"


def commands():
    """Those without a colour here take the terminal's own."""
    folder = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    # fastfetch reports what it runs in by the processes above it, so a shell takes this place.
    fetch = 'printf "\\n%.0s" $(seq "$1"); fastfetch --config "$0"; printf "\\033[?25l"; exec sleep infinity'
    # Long lines end at the edge instead of going on below; the numbers take five columns.
    colours = 'cut -c "1-$(($2 - 6))" "$0" | bat --language=nix --theme=ansi --style=numbers --paging=never --line-range="11:$(($1 + 9))"; exec sleep infinity'
    # Each tree has 80 seconds. If cbonsai ends by itself, something is wrong, and so does this.
    bonsai = """while :; do for tree in $(shuf -e $0); do
        timeout --foreground 80 cbonsai --live --infinite --wait 600 --time 0.002 --life 40 --multiplier 3 --base 2 --seed "$tree"
        [ $? = 124 ] || exit
    done; done"""
    rows, columns, _, _ = canvas()
    # rmatrix fades to black. On dark glass only the upper half of a tail is seen, so it is longer.
    tails = ["--bold", "--density", "1", "--tail-min", "24", "--tail-max", "70"] if mode() == "dark" else ["--density", "0.9"]
    return {
        "matrix": ["rmatrix", "--color", palette()["jade"], "--fps", "24", "--speed", "0.6", *tails],
        "fetch": ["bash", "-c", fetch, f"{folder}/fastfetch/showcase-{mode()}.jsonc", str(max(1, (rows - 24) // 2))],
        "monitor": ["dgop", "top"],
        "bonsai": ["bash", "-c", bonsai, TREES],
        "aquarium": ["asciiquarium", "--transparent"],
        "pipes": ["pipes-rs", "--color-mode", "ansi", "--kinds", "curved", "--pipe-num", "4", "--fps", "20", "--turn-chance", "0.12"],
        # The colours of this system, as they are defined.
        "code": ["bash", "-c", colours, os.path.join(SHARE, "mineral-jade.nix"), str(rows), str(columns)],
    }  # fmt: skip


def tile(name):
    os.write(1, b"\033[?25l")  # no cursor
    while not os.path.exists(START):  # the window has not its size yet
        if not os.path.exists(SPACES):
            return  # closed before it was open. (After an error this early Ghostty keeps the window.)
        time.sleep(0.03)
    if name == "sea":
        sea()
    command = commands()[name]
    os.execvp(command[0], command)


def main():
    parser = argparse.ArgumentParser(prog="showcase", description="Terminals of every shape, arranged on the wallpaper. Run it again to end it.")
    parser.add_argument("command", nargs="?", choices=["toggle", "open", "close", "shot", "tile"], default="toggle", metavar="open|close|shot")
    parser.add_argument("name", nargs="?", help=argparse.SUPPRESS)
    parser.add_argument("--mirror", action="store_true", help="on the right, for a wallpaper whose subject is on the left")
    options = parser.parse_args()
    if options.command == "tile":
        tile(options.name)
        return
    if "NIRI_SOCKET" not in os.environ:
        sys.exit("showcase: not in a niri session")
    opened = False
    try:
        with alone(wait=options.command == "close"):
            if options.command == "close" or (options.command == "toggle" and open_windows()):
                close_showcase()
            elif not open_windows():
                open_showcase(options.mirror)
                opened = True
    except BlockingIOError:
        return
    if options.command == "shot":
        if opened:
            time.sleep(10)  # the tree has to grow
        if windows := open_windows():
            look_at(windows)  # the picture is of the workspace in view
            time.sleep(0.6)
            subprocess.run(["dms", "screenshot", "full"], check=False)


if __name__ == "__main__":
    main()
