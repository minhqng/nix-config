# NUN Keymap & Gesture Reference (`umbriel`)

Authoritative reference derived directly from [`modules/home/desktop/nun/umbriel.nix`](../modules/home/desktop/nun/umbriel.nix) (`Mod = Super` on DRM sessions). Total configured keybinds: `122` (`0` validation diagnostics via `umbriel config validate`).

---

## 1. Shell Surfaces, Launcher & Session

| Shortcut | Action | Notes |
|---|---|---|
| `Mod` *(tap release)* / `Mod+D` | `noctalia msg panel-toggle launcher` | Primary tap launcher with explicit `Mod+D` chord fallback |
| `Mod+Period` | `noctalia msg panel-toggle launcher /emo` | Opens launcher directly on Emoji picker (resolves Rev 3.0 `consume_right` collision) |
| `Mod+V` | `noctalia msg panel-toggle clipboard` | Encrypted clipboard history panel |
| `Mod+S` | `noctalia msg panel-toggle control-center` | Noctalia Control Center (`home` / quick settings) |
| `Mod+N` | `noctalia msg panel-toggle control-center notifications` | Opens Notification Center directly |
| `Mod+Comma` | `noctalia msg settings-toggle` | Noctalia Settings window (`1020x900` floating) |
| `Mod+Slash` | `cheatsheet-toggle` | Umbriel live keybind reference (`940x640` floating) |
| `Mod+Escape` | `noctalia msg panel-toggle session` | Interactive Lock / Suspend / Reboot / Shutdown menu |
| `Mod+Ctrl+Escape` | `noctalia msg session lock` | Immediate screen lock (relocated from `Mod+Alt+L` so `Mod+Alt+H/L` owns monitor focus) |
| `Mod+Shift+Escape` | `shortcuts-inhibit-toggle` | Bypass compositor key grabs (useful inside VM consoles) |

---

## 2. Applications & Scratchpads

| Shortcut | Action | Notes |
|---|---|---|
| `Mod+Return` | `spawn ghostty` | Standard tiled terminal (`0.5` column width) |
| `Mod+Grave` | `scratchpad-toggle terminal` | Dedicated floating Ghostty (`com.mitchellh.ghostty.scratchpad`, spawns on demand, `72% x 68%`) |
| `Mod+B` | `spawn firefox` | Primary web browser |
| `Mod+C` | `spawn code` | Visual Studio Code |
| `Mod+E` | `spawn luciole` | Native Wayland file manager |
| `Mod+Shift+S` | `spawn missioncenter` | Graphical system monitor (`68% x 72%` floating) |
| `Mod+Space` | `scratchpad-toggle stash` | General multi-window holding scratchpad (`stash`) |
| `Mod+Shift+Space` | `window-move-to-scratchpad stash` | Move focused window into `stash` |
| `Mod+Ctrl+Space` | `window-restore-from-scratchpad stash` | Return visible `stash` window back to its source workspace |
| `Mod+Tab` | `scratchpad-focus-next stash` | Cycle visible `stash` windows |

---

## 3. Screenshots & Color Picker

| Shortcut | Action | Notes |
|---|---|---|
| `Print` | `noctalia msg screenshot-region` | Interactive region capture (save + clipboard PNG) |
| `Shift+Print` | `noctalia msg screenshot-fullscreen` | Focused monitor fullscreen capture |
| `Alt+Print` | `noctalia msg screenshot-window` | Focused native/Wayland window capture |
| `Mod+Shift+A` | `noctalia msg screenshot-region --annotate` | Region capture into Noctalia Annotation Editor |
| `Mod+Ctrl+Print` | `noctalia msg color-pick` | Interactive magnifier color picker (`#RRGGBB` copied) |

---

## 4. Window Focus, Sizing, Scrolling & Tabs

| Shortcut | Action | Notes |
|---|---|---|
| `Alt+Tab` / `Alt+Shift+Tab` | `noctalia msg window-switcher hold [reverse]` | MRU visual preview switcher |
| `Mod+H/J/K/L` / `Arrows` | `window-focus-{left,down,up,right}` | Directional window focus (`Mod+F1` cycles linear next) |
| `Mod+Shift+H/J/K/L` / `Shift+Arrows` | `column-move-{left,right}`, `window-move-{down,up}` | Move columns along strip or rows within column |
| `Mod+Alt+H/L` & `Mod+Alt+Left/Right` | `output-focus-left` / `output-focus-right` | Jump focus symmetrically between `eDP-1` and `HDMI-A-1` |
| `Mod+Alt+Shift+H/L` & `Mod+Alt+Shift+Left/Right` | `column-move-to-output-left` / `right` | Move focused window/column to adjacent monitor |
| `Mod+Q` / `Mod+Shift+Q` | `window-close` / `window-kill` | Graceful close vs immediate `SIGKILL` |
| `Mod+F` / `Mod+M` / `Mod+Ctrl+F` / `Mod+Alt+F` | Fullscreen / Maximize-edges / Maximize / Windowed-FS | Window state toggles |
| `Mod+Shift+F` / `Mod+Shift+T` / `Mod+P` | Toggle floating / Switch float-tile focus / Pin on top | Relocated floating toggle to `Mod+Shift+F` |
| `Mod+R` / `Mod+Shift+R` / `Mod+Shift+C` | Cycle extent (`1/3`, `1/2`, `2/3`) / Reverse / Center column | Primary scrolling controls |
| `Mod+Ctrl+H/L` & `Mod+Ctrl+Left/Right` & `Mod+Minus/Equal` | `window-modify-primary-extent -0.05` / `+0.05` | Incremental column width adjustment |
| `Mod+Ctrl+J/K` & `Mod+Ctrl+Down/Up` & `Mod+Ctrl+Minus/Equal` | `window-modify-secondary-extent -0.05` / `+0.05` | Incremental row height adjustment |
| `Mod+BracketLeft` / `Mod+BracketRight` | `window-consume-or-expel-left` / `right` | Merge into adjacent column or split out (`[` / `]`) |
| `Mod+Ctrl+Comma` / `Mod+Ctrl+Period` | `window-consume-from-left` / `right` | Pull neighbor column into current column |
| `Mod+T` | `column-toggle-tabbed` | Convert stacked column into tabbed group (or revert) |
| `Mod+Shift+Comma` / `Mod+Shift+Period` | `column-focus-tab-previous` / `next` | Step tabs (`<` / `>`) inside focused tabbed column |

---

## 5. Workspaces, Overview, Mouse & Hardware Keys

- **Workspaces**: `Mod+1..9` switch (`Mod+Shift+1..9` move window); `Mod+Page_Up`/`Mod+Page_Down` previous/next (`Mod+Shift+Page_Up`/`Page_Down` move window); `Mod+Apostrophe` (`'`) jumps to previously active workspace.
- **Overview**: `Mod+O` (`overview-toggle` filmstrip); `Mod+Shift+O` (`overview-toggle spread` all-window spread).
- **`Mod+Space` Scratchpad Stash Rationale**: Preserved on `stash` (matching Rev 3.0 and Umbriel's built-in default `Mod+Space` / `Mod+Shift+Space` / `Mod+Ctrl+Space` / `Mod+Tab`) because `Mod` tap + `Mod+D` cleanly own the launcher, `Mod+Grave` owns the terminal scratchpad, and `Ctrl+Space` stays exclusively with Fcitx5 Lotus.
- **Pointer / Zoom**: `Mod+WheelUp`/`Down` focuses left/right along scrolling strip; `Mod+Ctrl+WheelUp`/`Down` zooms output (`zoom-in`/`zoom-out`).
- **Touchpad Gestures (`libinput`)**:
  - `natural_scroll = true`, `tap = true`, `tap_and_drag = true`, `disable_while_typing = true`, `clickfinger`.
  - **3-finger swipe**: vertical switches workspaces; horizontal scrolls the column strip.
  - **4-finger swipe**: up opens Workspace Overview; down opens All-Window Spread.
- **Hardware Function Keys (`allow_when_locked = true`)**: Volume Up/Down/Mute, Mic Mute (`XF86AudioMicMute`), Media Play/Next/Prev, Backlight Up/Down -> dispatched cleanly through `noctalia msg`.
- **Input Method Boundary**: Fcitx5 Lotus uses `Ctrl+Space` and `Ctrl+Shift` solely inside clients/text-input; Umbriel grabs zero overlapping Ctrl-only bindings.
