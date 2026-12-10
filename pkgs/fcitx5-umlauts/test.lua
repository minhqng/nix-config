-- Behaviour of umlauts.lua against a stub of fcitx5-lua's API (run by the package check).
local committed, im = {}, "keyboard-de-us"
local KeyState = { Shift = 1, CapsLock = 2, Ctrl = 4, Alt = 8, Super = 64 }
package.preload["fcitx"] = function()
  return {
    KeyState = KeyState,
    EventType = { KeyEvent = 1, FocusOut = 2 },
    watchEvent = function() end,
    currentInputMethod = function() return im end,
    commitString = function(s) committed[#committed + 1] = s end,
  }
end
dofile(arg[1])

local ALT_L, ALT_R = 0xffe9, 0xffea
local A, a, o, u, s, x = 0x41, 0x61, 0x6f, 0x75, 0x73, 0x78
local Alt, Shift, Caps, Ctrl = KeyState.Alt, KeyState.Shift, KeyState.CapsLock, KeyState.Ctrl

local function check(name, cond)
  if not cond then
    error("FAIL: " .. name, 2)
  end
  print("ok   " .. name)
end

local function key(sym, state, release) return umlauts_key(sym, state, release or false) end
local function last() return committed[#committed] end

-- Left Alt + a / o / u / s
key(ALT_L, 0)
check("Left Alt+a filtered", key(a, Alt) == true and last() == "ä")
check("release of a swallowed", key(a, Alt, true) == true)
local function tap(sym, state)
  local filtered = key(sym, state)
  check("release matches press", key(sym, state, true) == filtered)
  return filtered
end
tap(o, Alt); check("Left Alt+o", last() == "ö")
tap(u, Alt); check("Left Alt+u", last() == "ü")
tap(s, Alt); check("Left Alt+s", last() == "ß")
check("Left Alt+Shift+a", tap(A, Alt | Shift) == true and last() == "Ä")
check("Left Alt+a with Caps Lock", tap(A, Alt | Caps) == true and last() == "Ä")
check("Left Alt+x passes", tap(x, Alt) == false)
check("Ctrl+Left Alt+a passes", tap(a, Alt | Ctrl) == false)
-- Alt released before the letter: the letter's release is still swallowed.
check("press with Alt", key(u, Alt) == true and last() == "ü")
key(ALT_L, Alt, true)
check("late release swallowed", key(u, 0, true) == true)

-- Right Alt is left alone
local before = #committed
key(ALT_R, 0)
check("Right Alt+a passes", key(a, Alt) == false and #committed == before)
check("its release passes", key(a, Alt, true) == false)
key(ALT_R, Alt, true)

-- A key without Alt resets a missed Left Alt release
key(ALT_L, 0)
key(x, 0)
check("stale Left Alt cleared", tap(a, Alt) == false)

-- Only in German (US)
im = "lotus"
key(ALT_L, 0)
check("inactive under Lotus", tap(a, Alt) == false)
key(ALT_L, Alt, true)
im = "keyboard-de-us"

-- Plain typing untouched
check("plain a passes", tap(a, 0) == false)
umlauts_reset()
print("all umlaut checks passed")
