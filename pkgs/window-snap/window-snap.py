"""window-snap: window keys that work as on Windows and GNOME, for niri's scrolling layout.

niri keeps windows in columns on an endless strip; here every app fills the screen when it
opens (niri.kdl). These commands arrange that strip the way the snap keys of other desktops
arrange floating windows. One run per key press:

  left, right  split the screen with the app used last, this one on that side; again: 2/3,
               then 1/3; the other side: swap. An app alone takes that half of the screen,
               and the next app opened there gets the other half
  up           fill the screen (the other half of a split fills it again too)
  down         smaller: a floating window in the middle; again: hide
  fill         fill the screen, or back to what it was before: its half, or the floating size
  hide         out of the way: the app goes to the end of the strip and the one used before
               it comes back; with no other app, an empty workspace
  arrange      every app of the workspace side by side; again: each fills the screen

Dialogs and small tools (whatever opens floating: the calculator, picture-in-picture) keep
their size: the four directions move them over a 3x3 grid of places on the screen, and hide
parks them in Dux Shell's scratchpad.

  watch        the user service: follows niri's events and does what no key press can
               (see Watcher)

Only what niri cannot report is recorded, in $XDG_RUNTIME_DIR: which two windows were split,
which one waits for its other half, which apps float or were hidden. A record that no longer
matches the layout (a window moved, resized or closed some other way) is ignored.
"""

import collections
import fcntl
import json
import os
import re
import socket
import subprocess
import sys
import time

SHARES = (50, 67, 33)  # percent of the width for the window being snapped, press by press
SHRUNK_WIDTH, SHRUNK_HEIGHT = 0.62, 0.78  # of the screen
MIRROR = "at.yrlf.wl_mirror"  # the presentation mirror (display-mode) is not an app window

Area = collections.namedtuple("Area", "left top width height")


class Niri:
    """niri's IPC socket: one JSON request per line, one JSON reply per line."""

    def __init__(self, path):
        self.socket = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.socket.settimeout(5)
        self.socket.connect(path)
        self.stream = self.socket.makefile("rw", encoding="utf-8")

    def request(self, request):
        self.stream.write(json.dumps(request) + "\n")
        self.stream.flush()
        reply = json.loads(self.stream.readline())
        if "Err" in reply:
            raise RuntimeError(f"niri: {reply['Err']} (request: {request})")
        return reply["Ok"]

    def get(self, what):
        return self.request(what)[what]

    def act(self, action, **arguments):
        self.request({"Action": {action: arguments}})


class Records:
    """What was split, floated and hidden in this niri session (window ids restart with it)."""

    def __init__(self, socket_path):
        runtime = os.environ.get("XDG_RUNTIME_DIR") or os.path.dirname(socket_path)
        folder = os.path.join(runtime, "window-snap")
        os.makedirs(folder, mode=0o700, exist_ok=True)
        self.path = os.path.join(folder, os.path.basename(socket_path) + ".json")
        # Two quick presses take turns, so the second one sees what the first one did.
        self.lock = open(self.path + ".lock", "w", encoding="utf-8")
        fcntl.flock(self.lock, fcntl.LOCK_EX)
        try:
            with open(self.path, encoding="utf-8") as file:
                stored = json.load(file)
        except (OSError, ValueError):
            stored = {}
        self.splits = self.by_id(stored, "splits")  # workspace: the two windows
        self.halves = self.by_id(stored, "halves")  # workspace: a window alone in its half
        self.hidden = self.by_id(stored, "hidden")  # window: when it was hidden
        self.shown = self.by_id(stored, "shown")  # window: when a key put it on the screen
        self.floated = set(stored.get("floated", []))  # apps, tiled when they opened
        self.stored = self.data()

    def data(self):
        return json.dumps(
            {
                "splits": self.splits,
                "halves": self.halves,
                "hidden": self.hidden,
                "shown": self.shown,
                "floated": sorted(self.floated),
            }
        )

    @staticmethod
    def by_id(stored, name):
        return {int(key): value for key, value in stored.get(name, {}).items()}

    def forget_closed(self, ids):
        self.hidden = {k: v for k, v in self.hidden.items() if k in ids}
        self.shown = {k: v for k, v in self.shown.items() if k in ids}
        self.floated &= ids
        self.splits = {k: v for k, v in self.splits.items() if {v["left"], v["right"]} <= ids}
        self.halves = {k: v for k, v in self.halves.items() if v["window"] in ids}

    def __enter__(self):
        return self

    def __exit__(self, *_):
        data = self.data()
        if data != self.stored:
            with open(self.path + ".new", "w", encoding="utf-8") as file:
                file.write(data)
            os.replace(self.path + ".new", self.path)
        self.lock.close()


def window_gap():
    """The gap Dux Shell sets for niri (dms/layout.kdl), in logical pixels."""
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    try:
        with open(os.path.join(config, "niri/dms/layout.kdl"), encoding="utf-8") as file:
            return float(re.search(r"^\s*gaps\s+([\d.]+)", file.read(), re.M).group(1))
    except (OSError, AttributeError):
        return 8.0


def last_focus(window):
    """On the clock of time.monotonic(). niri counts a focus once it has lasted a moment."""
    stamp = window["focus_timestamp"]
    return stamp["secs"] + stamp["nanos"] / 1e9 if stamp else -1


class Desk:
    """A window (the active one unless given), its workspace, and the moves on it."""

    def __init__(self, niri, records, window_id=None):
        self.niri = niri
        self.records = records
        self.gap = window_gap()
        self.refresh()
        records.forget_closed(set(self.windows))
        self.workspaces = {w["id"]: w for w in niri.get("Workspaces")}
        if window_id is None:
            # Not the window with the keyboard: none has it while a menu is open, or while
            # four fingers are down (niri then expects its overview gesture).
            window_id = next((w["active_window_id"] for w in self.workspaces.values() if w["is_focused"]), None)
        self.window = self.windows.get(window_id)
        if (
            self.window is None
            or self.window["workspace_id"] is None  # held by the mouse
            or self.window["app_id"] == MIRROR
        ):
            self.window = None
            return
        self.workspace = self.workspaces[self.window["workspace_id"]]
        screen = niri.get("Outputs")[self.workspace["output"]]["logical"]
        self.width, self.height = screen["width"], screen["height"]

    # --- what is on the screen -----------------------------------------------------------

    def refresh(self):
        self.windows = {w["id"]: w for w in self.niri.get("Windows")}

    def here(self):
        """The windows of this workspace, in strip order, floating ones last."""
        return sorted(
            (w for w in self.windows.values() if w["workspace_id"] == self.workspace["id"]),
            key=lambda w: (w["is_floating"], w["layout"]["pos_in_scrolling_layout"] or [0, 0]),
        )

    def column(self, window_id):
        return self.windows[window_id]["layout"]["pos_in_scrolling_layout"][0]

    def is_stacked(self, window_id):
        column = self.column(window_id)
        return any(
            w["id"] != window_id and not w["is_floating"] and self.column(w["id"]) == column
            for w in self.here()
        )

    def is_app(self, window):
        """An app window, as opposed to a dialog or a small tool, which opens floating."""
        if window["app_id"] == MIRROR:
            return False
        return not window["is_floating"] or window["id"] in self.records.floated

    def is_hidden(self, window):
        hidden_at = self.records.hidden.get(window["id"])
        if hidden_at is None or window["id"] == self.window["id"]:
            return False
        return self.last_seen(window) <= hidden_at

    def last_seen(self, window):
        """When it was in use, or put on the screen as the other half or behind a smaller one."""
        return max(last_focus(window), self.records.shown.get(window["id"], -1))

    def other_apps(self):
        """The workspace's other app windows, the last seen first, hidden ones at the end."""
        others = [w for w in self.here() if w["id"] != self.window["id"] and self.is_app(w)]
        others.sort(key=self.last_seen, reverse=True)
        return sorted(others, key=self.is_hidden)

    def is_filling(self, window):
        return (
            not window["is_floating"]
            and window["layout"]["tile_size"][0] >= self.width - 2 * self.gap - 4
        )

    def fits_the_screen(self, *window_ids):
        """Whether these columns side by side are exactly as wide as the screen."""
        widths = [self.windows[w]["layout"]["tile_size"][0] for w in window_ids]
        together = sum(widths) + (len(widths) + 1) * self.gap
        return abs(together - self.width) <= self.width * 0.03

    def halves(self):
        """The recorded split this window is part of, if both halves are still tiled here, each
        in a column of its own. Its sides are the ones on the strip now: the mouse or
        Super+Ctrl+Shift+arrow may have swapped them."""
        record = self.records.splits.get(self.workspace["id"])
        if not record or self.window["id"] not in (record["left"], record["right"]):
            return None
        left, right = record["left"], record["right"]
        for window_id in (left, right):
            window = self.windows[window_id]
            if window["is_floating"] or window["workspace_id"] != self.workspace["id"]:
                return None
            if self.is_stacked(window_id):
                return None
        if self.column(right) == self.column(left) - 1:
            record.update(left=right, right=left, share=100 - record["share"])
        return record

    def are_neighbours(self, record):
        return self.column(record["right"]) == self.column(record["left"]) + 1

    def split(self):
        """The same, if the two still stand side by side as they were placed."""
        record = self.halves()
        if not record or not self.are_neighbours(record):
            return None
        # A window takes its new size when its app draws it, so within a second of the last
        # press the record is right and the reported sizes may not be.
        settled = time.monotonic() - record["at"] > 1
        if (
            settled
            and not record["filled"]
            and not self.fits_the_screen(record["left"], record["right"])
        ):
            return None
        return record

    # --- moves ---------------------------------------------------------------------------

    def focus(self, window_id):
        self.niri.act("FocusWindow", id=window_id)

    def set_width(self, window_id, percent):
        self.niri.act("SetWindowWidth", id=window_id, change={"SetProportion": float(percent)})

    def leave_fullscreen(self, window):
        """Setting a width ends every other state, a real full screen excepted."""
        width, height = window["layout"]["tile_size"]
        if width < self.width - 1 or height < self.height - 1:
            return
        # Without a bar, a window maximized to the edges has the screen's size as well.
        if any(
            layer["namespace"] == "dms:bar" and layer["output"] == self.workspace["output"]
            for layer in self.niri.get("Layers")
        ):
            self.niri.act("FullscreenWindow", id=window["id"])

    def into_own_column(self, window_id):
        """Tiled, and alone in its column."""
        self.leave_fullscreen(self.windows[window_id])
        if self.windows[window_id]["is_floating"]:
            self.niri.act("MoveWindowToTiling", id=window_id)
            self.refresh()
        elif self.is_stacked(window_id):
            self.niri.act("ConsumeOrExpelWindowRight", id=window_id)
            self.refresh()
        self.records.floated.discard(window_id)
        self.records.hidden.pop(window_id, None)

    def fill(self, window_id):
        self.into_own_column(window_id)
        self.set_width(window_id, 100)

    def into_floating(self, window_id, behind=None):
        """Floating, with this app behind it."""
        self.leave_fullscreen(self.windows[window_id])
        if not self.windows[window_id]["is_floating"]:
            if behind:
                self.focus(behind["id"])
                self.records.shown[behind["id"]] = time.monotonic()
            self.niri.act("MoveWindowToFloating", id=window_id)
            self.focus(window_id)
        self.records.floated.add(window_id)
        self.records.hidden.pop(window_id, None)

    def place_floating(self, window_id, x, y, width=None, height=None):
        """Sizes are set in pixels, because niri would centre by the size before the change."""
        if width is not None:
            self.niri.act("SetWindowWidth", id=window_id, change={"SetFixed": round(width)})
            self.niri.act("SetWindowHeight", id=window_id, change={"SetFixed": round(height)})
        self.niri.act(
            "MoveFloatingWindow", id=window_id, x={"SetFixed": float(x)}, y={"SetFixed": float(y)}
        )

    def working_area(self, window_id):
        """The screen without the bar, measured by moving the floating window to its corner and
        its centre (niri does not report it; nothing is drawn in between)."""

        def position(percent):
            change = {"SetProportion": float(percent)}
            self.niri.act("MoveFloatingWindow", id=window_id, x=change, y=change)
            self.refresh()
            return self.windows[window_id]["layout"]["tile_pos_in_workspace_view"]

        (left, top), (centre_x, centre_y) = position(0), position(50)
        return Area(left, top, 2 * (centre_x - left), 2 * (centre_y - top))

    # --- splits --------------------------------------------------------------------------

    def end_split(self, except_for=()):
        """The windows of the workspace's split fill the screen again."""
        self.records.halves.pop(self.workspace["id"], None)
        record = self.records.splits.pop(self.workspace["id"], None)
        if not record or record["filled"]:
            return
        for window_id in (record["left"], record["right"]):
            window = self.windows.get(window_id)
            if (
                window
                and window_id not in except_for
                and window["workspace_id"] == self.workspace["id"]
                and not window["is_floating"]
            ):
                self.fill(window_id)

    def split_with(self, partner, side):
        """This window on `side`, the partner on the other one."""
        window_id = self.window["id"]
        self.end_split(except_for=(window_id, partner))
        self.into_own_column(partner)
        self.into_own_column(window_id)
        self.place_beside(partner, side)
        pair = (window_id, partner) if side == "left" else (partner, window_id)
        self.show_split(*pair, 50)

    def place_beside(self, partner, side):
        """Move the partner's column next to this window's, which is on `side`."""
        mine, theirs = self.column(self.window["id"]), self.column(partner)
        if side == "left":
            target = mine + 1 if theirs > mine else mine
        else:
            target = mine - 1 if theirs < mine else mine
        if target != theirs:
            self.focus(partner)
            self.niri.act("MoveColumnToIndex", index=target)
            self.refresh()

    def show_split(self, left, right, share):
        self.records.splits[self.workspace["id"]] = {
            "left": left,
            "right": right,
            "share": share,
            "filled": False,
            "at": time.monotonic(),
        }
        self.set_width(left, share)
        self.set_width(right, 100 - share)
        # The left one keeps its left edge while both shrink, so they move into place at once.
        self.focus(left)
        self.refresh()
        self.wait_for(lambda: self.fits_the_screen(left, right))
        self.show_halves(left, right)

    def wait_for(self, drawn):
        """Until the apps have drawn their new size, for a second at most (niri resizes windows
        together, and a heavy one can take a moment)."""
        deadline = time.monotonic() + 1
        while not drawn() and time.monotonic() < deadline:
            time.sleep(0.01)
            self.refresh()

    def show_together(self, *window_ids):
        """They fit on the screen exactly, but the view only follows the focus: going to the
        others first, and then back to the window in use, brings all of them into it."""
        mine = self.window["id"]
        for window_id in (*(w for w in window_ids if w != mine), mine):
            self.focus(window_id)

    def show_halves(self, left, right):
        self.show_together(left, right)
        self.records.shown[left] = self.records.shown[right] = time.monotonic()

    def reunite(self):
        """Show both halves again when one of them gets the focus."""
        record = self.halves()
        if not record or record["filled"]:
            return
        left, right = record["left"], record["right"]
        if not self.fits_the_screen(left, right):
            return  # resized since: no longer the split that was made
        if not self.are_neighbours(record):
            if self.window["id"] == left:
                self.place_beside(right, "left")
            else:
                self.place_beside(left, "right")
        self.show_halves(left, right)

    def half_alone(self, side):
        window_id = self.window["id"]
        self.records.splits.pop(self.workspace["id"], None)
        self.records.halves[self.workspace["id"]] = {"window": window_id, "side": side}
        if side == "left":
            self.into_own_column(window_id)
            self.set_width(window_id, 50)
            return
        # niri always shows a single column at the left edge, so the right half floats; it
        # is tiled again when it gets a neighbour or fills the screen.
        self.into_floating(window_id)
        area = self.working_area(window_id)
        self.place_floating(
            window_id,
            area.width / 2 + self.gap / 2,
            self.gap,
            area.width / 2 - 1.5 * self.gap,
            area.height - 2 * self.gap,
        )

    # --- commands ------------------------------------------------------------------------

    def snap(self, side):
        window_id = self.window["id"]
        record = self.split()
        if record and not record["filled"]:
            on = "left" if record["left"] == window_id else "right"
            if side == on:
                share = record["share"] if on == "left" else 100 - record["share"]
                share = SHARES[(SHARES.index(share) + 1) % 3] if share in SHARES else 50
                left_share = share if side == "left" else 100 - share
                self.show_split(record["left"], record["right"], left_share)
                return
        if record:
            partner = record["right"] if record["left"] == window_id else record["left"]
        else:
            others = self.other_apps()
            if not others:
                self.half_alone(side)
                return
            partner = others[0]["id"]
        self.split_with(partner, side)

    def left(self):
        self.snap("left") if self.is_app(self.window) else self.step(-1, 0)

    def right(self):
        self.snap("right") if self.is_app(self.window) else self.step(1, 0)

    def up(self):
        if not self.is_app(self.window):
            self.step(0, -1)
            return
        self.end_split(except_for=(self.window["id"],))
        self.fill(self.window["id"])
        self.focus(self.window["id"])

    def down(self):
        if not self.is_app(self.window):
            self.step(0, 1)
        elif self.window["is_floating"]:
            self.hide()
        else:
            self.shrink()

    def shrink(self):
        window_id = self.window["id"]
        others = self.other_apps()
        self.end_split(except_for=(window_id,))
        beside = sum(
            1 for w in self.here() if w["id"] != window_id and w["is_floating"] and self.is_app(w)
        )
        self.into_floating(window_id, behind=others[0] if others else None)
        area = self.working_area(window_id)
        height = SHRUNK_HEIGHT * area.height
        width = min(SHRUNK_WIDTH * area.width, 1.5 * height)
        step = 32 * (beside % 5)  # not exactly on top of the last one
        self.place_floating(
            window_id,
            (area.width - width) / 2 + step,
            (area.height - height) / 2 + step,
            width,
            height,
        )

    def toggle_fill(self):
        window_id = self.window["id"]
        record = self.split()
        if record and record["filled"]:
            self.show_split(record["left"], record["right"], record["share"])
        elif record:
            for half in (record["left"], record["right"]):
                self.set_width(half, 100)
            record["filled"] = True
            self.focus(window_id)
        elif self.is_filling(self.window):
            self.shrink()
        else:
            self.end_split(except_for=(window_id,))
            self.fill(window_id)
            self.focus(window_id)

    def hide(self):
        window_id = self.window["id"]
        if not self.is_app(self.window):
            # Dux's own command, so its scratchpad keys and the bar know the window.
            subprocess.run(["dms", "ipc", "call", "scratchpad", "move", ""], check=False)
            return
        others = [w for w in self.other_apps() if not self.is_hidden(w)]
        self.end_split(except_for=(window_id,))
        self.fill(window_id)
        self.focus(window_id)
        self.niri.act("MoveColumnToLast")
        if others:
            self.focus(others[0]["id"])
            self.records.hidden[window_id] = time.monotonic()
            return
        same_output = [
            w for w in self.workspaces.values() if w["output"] == self.workspace["output"]
        ]
        empty = max(same_output, key=lambda w: w["idx"])  # niri always keeps one there
        self.niri.act("FocusWorkspace", reference={"Id": empty["id"]})

    def arrange(self):
        apps = [w for w in self.here() if self.is_app(w)]
        if not apps:
            return
        self.records.splits.pop(self.workspace["id"], None)
        self.records.halves.pop(self.workspace["id"], None)
        columns = self.grid(len(apps))
        if len(apps) == 1 or self.is_arranged(apps, columns):
            for window in reversed(apps):  # from the bottom of a stack, which keeps the order
                self.fill(window["id"])
            self.focus(self.window["id"])
            return
        for window in reversed(apps):
            self.into_own_column(window["id"])
        if columns[0] < columns[-1]:  # the window in use gets the larger place
            self.focus(self.window["id"])
            self.niri.act("MoveColumnToFirst")
        self.refresh()
        ids = [w["id"] for w in self.here() if self.is_app(w)]
        heads = []
        for size in columns:
            stack, ids = ids[:size], ids[size:]
            heads.append(stack[0])
            for window_id in stack[1:]:
                self.niri.act("ConsumeOrExpelWindowLeft", id=window_id)
            for window_id in stack:
                self.niri.act("ResetWindowHeight", id=window_id)
            self.set_width(stack[0], 100 / len(columns))
        self.refresh()
        self.wait_for(lambda: self.fits_the_screen(*heads))
        self.show_together(heads[0], heads[-1])

    def is_arranged(self, apps, columns):
        """Whether these windows stand side by side already, so many to a column."""
        if any(w["is_floating"] or self.is_filling(w) for w in apps):
            return False
        stacks = collections.Counter(self.column(w["id"]) for w in apps)
        return [stacks[column] for column in sorted(stacks)] == columns

    def grid(self, count):
        """Windows per column. Three fit side by side on an ultrawide screen only."""
        ultrawide = self.width / self.height >= 2.1
        columns = {1: 1, 2: 2, 3: 3 if ultrawide else 2, 4: 2}.get(count, 3)
        if count > 9:
            columns = 4
        rows, extra = divmod(count, columns)
        return [rows + (index >= columns - extra) for index in range(columns)]

    def step(self, across, down):
        """One place further on the 3x3 grid for a small floating window, size kept."""
        window_id = self.window["id"]
        width, height = self.window["layout"]["tile_size"]
        x, y = self.window["layout"]["tile_pos_in_workspace_view"]
        area = self.working_area(window_id)
        places_x = self.places(area.width, width)
        places_y = self.places(area.height, height)
        self.place_floating(
            window_id,
            places_x[self.next_place(places_x, x - area.left, across)],
            places_y[self.next_place(places_y, y - area.top, down)],
        )

    def places(self, room, size):
        centre = (room - size) / 2
        if centre <= self.gap:  # as large as the screen: only one place
            return [centre] * 3
        return [self.gap, centre, room - size - self.gap]

    @staticmethod
    def next_place(places, current, direction):
        nearest = min(range(3), key=lambda index: abs(places[index] - current))
        return max(0, min(2, nearest + direction))


class Watcher:
    """What Windows and GNOME do by themselves and niri has no setting for:

    - the two halves of a split come back together when either gets the focus, also if an app
      opened in between them meanwhile;
    - when one half closes, floats or is dragged away with the mouse, the other fills the
      screen; when one is sent to another workspace or monitor, both do;
    - an app opened next to a lone half takes the other half;
    - Firefox names its extension windows (a password manager's unlock window) only after
      they are open, too late for a window rule, so they are floated here;
    - web apps installed from a browser fill the screen like other apps. The window rule that
      floats extension windows cannot tell them apart; their desktop file can;
    - the presentation mirror on the projector never keeps the keyboard: it stays with the
      slides, also when Alt+Tab or a key for the other monitor lands on the mirror.
    """

    EXTENSION_TITLE = re.compile(r"^Extension: \(")
    BROWSER_WINDOW = re.compile(r"^[a-z]+-[a-p]{32}-")

    def __init__(self, socket_path):
        self.socket_path = socket_path
        self.niri = Niri(socket_path)
        self.windows = {}  # every open window, by id, as niri last described it
        self.dragged = set()  # the ones held by the mouse
        self.focused = None  # the last window with the keyboard, the mirror excepted
        self.in_view = {}  # by workspace: the tiled window focused last, which its view shows

    def run(self):
        events = Niri(self.socket_path)
        events.request("EventStream")
        events.socket.settimeout(None)
        for line in events.stream:
            for name, event in json.loads(line).items():
                react = self.REACTIONS.get(name)
                if not react:
                    continue
                try:
                    react(self, event)
                except (RuntimeError, KeyError, TypeError) as error:
                    # The layout changed under the reaction, for example a window that closed
                    # at once; the next event starts from the new state.
                    print(f"{name}: {type(error).__name__}: {error}", file=sys.stderr)

    def windows_listed(self, event):
        self.windows = {w["id"]: w for w in event["windows"]}
        self.focused = next((w["id"] for w in event["windows"] if w["is_focused"]), None)
        self.in_view = {
            w["workspace_id"]: w["id"]
            for w in sorted(event["windows"], key=last_focus)
            if w["focus_timestamp"] and not w["is_floating"]
        }

    def window_changed(self, event):
        window = event["window"]
        window_id, title, app_id = window["id"], window["title"] or "", window["app_id"] or ""
        if window["workspace_id"] is None:
            # Held by the mouse, so on no workspace. What counts is where it is dropped.
            self.dragged.add(window_id)
            return
        before = self.windows.get(window_id)
        self.windows[window_id] = window
        is_extension = app_id == "firefox" and self.EXTENSION_TITLE.match(title)
        if before:
            is_dropped = window_id in self.dragged
            has_moved = before["workspace_id"] != window["workspace_id"]
            has_floated = window["is_floating"] and not before["is_floating"]
            self.dragged.discard(window_id)
            if is_dropped or has_moved or has_floated:
                with Records(self.socket_path) as records:
                    if has_floated and not is_extension:
                        records.floated.add(window_id)
                    self.check_split(records, window_id)
        if window["is_focused"]:
            self.focus_changed({"id": window_id})
        if not before and self.BROWSER_WINDOW.match(app_id):
            self.fill_web_app(window)
        elif not before and not window["is_floating"]:
            self.complete_half(window_id)
        if is_extension and (not before or before["title"] != title):
            self.float_extension(window)

    def window_closed(self, event):
        self.windows.pop(event["id"], None)
        self.dragged.discard(event["id"])
        with Records(self.socket_path) as records:
            self.check_split(records, event["id"])

    def check_split(self, records, window_id):
        """If this window no longer stands beside the other half of its split, what is left of
        the two fills the screen."""
        for workspace_id, record in list(records.splits.items()):
            pair = (record["left"], record["right"])
            if window_id not in pair:
                continue
            desk = Desk(self.niri, records, window_id)
            if desk.window and desk.workspace["id"] == workspace_id:
                halves = desk.halves()
                if halves and desk.are_neighbours(halves):
                    continue
            records.splits.pop(workspace_id, None)
            for half in () if record["filled"] else pair:
                desk = Desk(self.niri, records, half)
                if desk.window and not desk.window["is_floating"]:
                    desk.set_width(half, 100)  # with the ones stacked on it, if any

    def focus_changed(self, event):
        window = self.windows.get(event["id"])
        if not window:
            return  # a launcher or menu has the keyboard; the window behind it stays the last
        window_id, workspace_id = window["id"], window["workspace_id"]
        if window["app_id"] == MIRROR:
            if self.focused in self.windows:
                self.niri.act("FocusWindow", id=self.focused)
            return
        self.focused = window_id
        if window["is_floating"]:
            return  # what the workspace shows below it stays
        before = self.in_view.get(workspace_id)
        self.in_view[workspace_id] = window_id
        with Records(self.socket_path) as records:
            record = records.splits.get(workspace_id)
            pair = (record["left"], record["right"]) if record else ()
            # From one half to the other nothing moves, nor right after a key press.
            if window_id in pair and before not in pair and time.monotonic() - record["at"] > 1:
                desk = Desk(self.niri, records, window_id)
                if desk.window:
                    desk.reunite()

    def complete_half(self, window_id):
        with Records(self.socket_path) as records:
            if not records.halves:
                return
            desk = Desk(self.niri, records, window_id)
            half = desk.window and records.halves.get(desk.workspace["id"])
            if not half or half["window"] == window_id or not desk.is_app(desk.window):
                return
            others = desk.other_apps()
            if [w["id"] for w in others] == [half["window"]] and not desk.is_filling(others[0]):
                desk.split_with(half["window"], "right" if half["side"] == "left" else "left")

    def fill_web_app(self, window):
        data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
        entry = os.path.join(data, "applications", window["app_id"] + ".desktop")
        if window["is_floating"] and os.path.exists(entry):
            with Records(self.socket_path) as records:
                desk = Desk(self.niri, records, window["id"])
                if desk.window:
                    desk.fill(window["id"])

    def float_extension(self, window):
        if window["is_floating"]:
            return
        window_id = window["id"]
        with Records(self.socket_path) as records:
            desk = Desk(self.niri, records, window_id)
            if not desk.window:
                return
            self.niri.act("MoveWindowToFloating", id=window_id)
            area = desk.working_area(window_id)
            width, height = 420, min(640, area.height - 2 * desk.gap)
            left, top = (area.width - width) / 2, (area.height - height) / 2
            desk.place_floating(window_id, left, top, width, height)

    REACTIONS = {
        "WindowsChanged": windows_listed,
        "WindowOpenedOrChanged": window_changed,
        "WindowClosed": window_closed,
        "WindowFocusChanged": focus_changed,
    }


COMMANDS = {
    "left": Desk.left,
    "right": Desk.right,
    "up": Desk.up,
    "down": Desk.down,
    "fill": Desk.toggle_fill,
    "hide": Desk.hide,
    "arrange": Desk.arrange,
}


def main():
    command = sys.argv[1] if len(sys.argv) == 2 else None
    if command != "watch" and command not in COMMANDS:
        sys.exit("usage: window-snap " + "|".join([*COMMANDS, "watch"]))
    socket_path = os.environ.get("NIRI_SOCKET")
    if not socket_path:
        sys.exit("window-snap: NIRI_SOCKET is not set (not in a niri session)")
    if command == "watch":
        Watcher(socket_path).run()
        return
    with Records(socket_path) as records:
        desk = Desk(Niri(socket_path), records)
        if desk.window is not None:
            COMMANDS[command](desk)


if __name__ == "__main__":
    main()
