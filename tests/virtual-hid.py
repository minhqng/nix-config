"""HID devices for the VM tests, as a keyboard with VIA, a mouse and a number pad show them:

  Virtual Keyboard      an interface that keystrokes come from
  Virtual Keyboard VIA  the same keyboard's configuration interface
  Virtual Mouse Combo   a mouse and a keyboard behind one interface, as QMK's shared one
  Virtual Number Pad    keys on something that does not call itself a keyboard
"""

import os
import signal
import struct

CREATE2, BUS_USB = 11, 3

KEYBOARD = "05 01 09 06 a1 01 05 07 19 e0 29 e7 15 00 25 01 75 01 95 08 81 02 95 06 75 08 25 65 19 00 29 65 81 00 c0"
MOUSE = "05 01 09 02 a1 01 09 01 a1 00 05 09 19 01 29 03 15 00 25 01 95 08 75 01 81 02 05 01 09 30 09 31 15 81 25 7f 75 08 95 02 81 06 c0 c0"
NUMBER_PAD = KEYBOARD.replace("05 01 09 06", "05 01 09 07")
VIA = "06 60 ff 09 61 a1 01 09 62 15 00 26 ff 00 95 20 75 08 81 02 09 63 15 00 26 ff 00 95 20 75 08 91 02 c0"

DEVICES = {
    "Virtual Keyboard": KEYBOARD,
    "Virtual Keyboard VIA": VIA,
    "Virtual Mouse Combo": MOUSE + " " + KEYBOARD,
    "Virtual Number Pad": NUMBER_PAD,
}

devices = []
for name, descriptor in DEVICES.items():
    data = bytes.fromhex(descriptor)
    device = os.open("/dev/uhid", os.O_RDWR)
    os.write(device, struct.pack("<I128s64s64sHHIIII4096s", CREATE2, name.encode(), b"", b"", len(data), BUS_USB, 0x1209, 0xB00B, 1, 0, data))
    devices.append(device)
signal.pause()
