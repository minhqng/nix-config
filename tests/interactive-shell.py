"""The interactive shell with the user's real files, in a terminal of its own: what it reports to
Ghostty, what it keeps, and how it completes.

  interactive-shell.py HOME_FILES      (GHOSTTY_RESOURCES_DIR: Ghostty's shell integration)
"""

import os
import pty
import re
import select
import sys
import tempfile
import time

files, home = sys.argv[1], tempfile.mkdtemp()
for name in (".bashrc", ".inputrc", ".profile", ".config"):
    os.symlink(f"{files}/{name}", f"{home}/{name}")
os.mkdir(f"{home}/Documents")

child, terminal = pty.fork()
if child == 0:
    os.chdir(home)
    keep = {name: os.environ[name] for name in ("PATH", "GHOSTTY_RESOURCES_DIR")}
    environment = {"HOME": home, "TERM": "xterm-ghostty", "INPUTRC": f"{home}/.inputrc", "XDG_CACHE_HOME": f"{home}/cache"}
    os.execvpe("bash", ["bash", "-i"], environment | keep)


def until(pattern, seconds=20):
    """What the shell writes until the pattern appears in it."""
    text, deadline = "", time.monotonic() + seconds
    while not re.search(pattern, text):
        assert time.monotonic() < deadline, f"no {pattern!r} in {text!r}"
        if select.select([terminal], [], [], 0.1)[0]:
            text += os.read(terminal, 65536).decode(errors="replace")
    return text


def enter(keys):
    os.write(terminal, keys.encode())


PROMPT = r"\x1b\]133;B"  # where the prompt ends (OSC 133, as Ghostty reads it)
until(PROMPT)
for command, status in (("false", 1), ("(exit 7)", 7), ("true", 0)):
    enter(command + "\n")
    told = re.search(r"\x1b\]133;D;(\d+)", until(PROMPT))
    assert told and int(told[1]) == status, f"{command} is reported to Ghostty as {told and told[1]}, not {status}"
with open(f"{home}/.bash_history", encoding="utf-8") as history:
    assert "(exit 7)" in history.read(), "a command is not in the history file until the shell ends"
enter("cd doc\t")
until("Documents/")
print("shell: exit status, history and completion")
