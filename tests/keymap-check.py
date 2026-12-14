"""Keymap consistency: niri.kdl against the key tables in the docs.

Usage: keymap-check.py NIRI_KDL DOC.md...

- No key is bound twice. niri rejects exact duplicates itself, but it treats `Mod` and
  `Super` as different modifiers, so a mix of both could silently shadow a binding.
- Every key a docs table lists (first column of a table headed "Keys") is bound in the
  base configuration, so the guide cannot drift from the keymap.
"""

import re
import sys

MODIFIERS = {"mod": "super", "super": "super", "win": "super", "ctrl": "ctrl",
             "control": "ctrl", "shift": "shift", "alt": "alt"}

# Spellings used in the docs -> niri key names (compared case-insensitively).
DOC_KEYS = {"enter": "return", "esc": "escape", "del": "delete", "pgup": "page_up",
            "pgdn": "page_down", "←": "left", "→": "right", "↑": "up", "↓": "down",
            ",": "comma", ".": "period", "/": "slash", "-": "minus", "=": "equal",
            "[": "bracketleft", "]": "bracketright", "`": "grave", "backspace": "backspace"}


def normalise(combo: str, doc: bool = False) -> tuple:
    *mods, key = combo.split("+")
    key = key.lower()
    if doc:
        key = DOC_KEYS.get(key, key)
    try:
        return (frozenset(MODIFIERS[m.lower()] for m in mods), key)
    except KeyError as missing:
        sys.exit(f"keymap-check: unknown modifier {missing} in {combo!r}")


def bound_keys(kdl: str) -> list:
    """Key combinations of every `binds {}` block (including recent-windows)."""
    keys, depth, in_binds = [], 0, None
    for line in kdl.splitlines():
        # Strings first (they may hold braces or "//"), then the comment.
        code = re.sub(r'r#".*?"#|"(?:\\.|[^"\\])*"', '""', line).split("//", 1)[0]
        stripped = code.strip()
        if in_binds is None and re.match(r"binds\s*\{", stripped):
            in_binds = depth
        elif in_binds is not None and depth == in_binds + 1 and stripped:
            match = re.match(r"([^\s{]+)", stripped)
            if match and match.group(1) != "}":
                keys.append(match.group(1))
        depth += code.count("{") - code.count("}")
        if in_binds is not None and depth <= in_binds:
            in_binds = None
    return keys


def documented_keys(markdown: str) -> list:
    keys, in_table = [], False
    for line in markdown.splitlines():
        if not line.startswith("|"):
            in_table = False
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if cells[0] == "Keys":
            in_table = True
            continue
        if in_table and not set(cells[0]) <= set("-: "):
            keys += [m[2].strip() for m in re.finditer(r"(`+)(.+?)\1", cells[0])]
    return keys


def main() -> None:
    kdl_path, docs = sys.argv[1], sys.argv[2:]
    combos = bound_keys(open(kdl_path, encoding="utf-8").read())
    if len(combos) < 50:
        sys.exit(f"keymap-check: only {len(combos)} bindings parsed from {kdl_path}")
    seen, failures = {}, []
    for combo in combos:
        key = normalise(combo)
        if key in seen:
            failures.append(f"{combo} is bound twice (also as {seen[key]})")
        seen[key] = combo
    for doc in docs:
        for combo in documented_keys(open(doc, encoding="utf-8").read()):
            if normalise(combo, doc=True) not in seen:
                failures.append(f"{doc}: {combo} is documented but not bound")
    for failure in failures:
        print(f"FAIL: {failure}")
    if failures:
        sys.exit(1)
    print(f"ok   {len(combos)} bindings, no duplicates; documented keys are bound")


if __name__ == "__main__":
    main()
