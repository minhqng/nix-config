-- German umlauts on Left Alt for the "German (US)" input method (keyboard-de-us), which
-- otherwise types exactly like the US layout. Only while that input method is active:
--   Left Alt+a o u s  ->  ä ö ü ß      Left Alt+Shift (or Caps Lock)  ->  Ä Ö Ü ẞ
-- Right Alt, Ctrl+Alt and Super combinations pass through untouched, as does every
-- other Alt shortcut, and nothing happens under Lotus (Vietnamese).
local fcitx = require("fcitx")

local IM = "keyboard-de-us"
local ALT_L = 0xffe9
local ALT = fcitx.KeyState.Alt
local BLOCKING = fcitx.KeyState.Ctrl | fcitx.KeyState.Super

local lower = { [0x61] = "ä", [0x6f] = "ö", [0x75] = "ü", [0x73] = "ß" }
local upper = { [0x41] = "Ä", [0x4f] = "Ö", [0x55] = "Ü", [0x53] = "ẞ" }

local leftAltDown = false
local consumed = {} -- letters whose press was replaced, so their release is swallowed too

local function base(sym)
  if sym >= 0x41 and sym <= 0x5a then
    return sym + 0x20
  end
  return sym
end

function umlauts_key(sym, state, release)
  if sym == ALT_L then
    leftAltDown = not release
    return false
  end

  if release then
    local key = base(sym)
    if consumed[key] then
      consumed[key] = nil
      return true
    end
    return false
  end

  -- A key pressed without Alt means Alt is up, whatever events were missed.
  if state & ALT == 0 then
    leftAltDown = false
    return false
  end
  if not leftAltDown or state & BLOCKING ~= 0 then
    return false
  end
  if fcitx.currentInputMethod() ~= IM then
    return false
  end

  local text = lower[sym] or upper[sym]
  if text == nil then
    return false
  end
  consumed[base(sym)] = true
  fcitx.commitString(text)
  return true
end

function umlauts_reset()
  leftAltDown = false
  consumed = {}
end

fcitx.watchEvent(fcitx.EventType.KeyEvent, "umlauts_key")
fcitx.watchEvent(fcitx.EventType.FocusOut, "umlauts_reset")
