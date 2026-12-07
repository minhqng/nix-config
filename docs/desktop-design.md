# Mineral Jade Desktop Design System (Revision 3.1)

**Design identity:** Mineral Jade  
**Philosophy:** Quiet precision. Organic geometry. Intentional interaction.

---

## 1. Visual Architecture & Design Principles

1. **Tonal restraint over chrome**: Dark surfaces anchor in deep mineral obsidian (`#101719` → `#162023` → `#1C292C` → `#2B3F42` elevated hover) instead of harsh `#000000` black or saturated purple/neon grays.
2. **Organic floating capsules without continuous strip**: Noctalia renders a transparent `34 px` top edge (`background_opacity = 0.0`, `compositor_blur = false`, `shadow = false`, `dead_zone.click_through = true`) containing compact `29 px`-tall pill capsules (`capsule_thickness = 0.86`, `1 px` `outline_variant` border, `0.95` fill opacity, `8 px` padding, `5 px` top margin) and `dock.enabled = false`. (A `28 px` ultra-compact option stays reserved until post-reboot visual inspection confirms icon alignment and click comfort at `1.5x` HiDPI.)
3. **Swiss editorial typographic hierarchy**:
   - **UI typeface**: `Inter` across Noctalia shell surfaces, Luciole (`gtk-font-name` / desktop default), Umbriel tab bars (`Inter Medium 10`), and Noctalia Greeter (`time_font_size = 84`, `date_font_size = 15`).
   - **Code & terminal typeface**: `JetBrainsMono Nerd Font Mono` (Ghostty size `11`, VS Code, Starship `catppuccin-powerline` preset preserved untouched).
   - **Bar sizing**: `Style::fontSizeBody (14 px) × bar.font_scale (0.90) = 12.60 px` at weight `500`; panel headings stay clear at `16–20 px`, corner radii use `shell.corner_radius_scale = 1.6` (`19.2 px` panels).
4. **Desktop isolation invariant**: Mineral Jade applies exclusively to the **NUN** profile (`profiles/desktop-nun.nix` & `modules/home/desktop/nun/*`). The non-inherited **GNOME** specialisation remains clean and unmanaged by Noctalia.

---

## 2. Authoritative Color Tokens & Contrast Matrix

Single authoritative Nix source: [`assets/theme/mineral-jade.nix`](../assets/theme/mineral-jade.nix), feeding Noctalia `customPalettes`, Noctalia built-in Luciole palette sync, Umbriel `[colors.*]`, and `noctalia-greeter` `[appearance.palette]`.

### MineralJade (Default Signature Palette)

| Role | Dark Mode | Light Mode | Semantic Use |
|---|---|---|---|
| `surface` | `#101719` | `#EEF3F1` | Base canvas, lockscreen tint, wallpaper fallback |
| `surface_container` | `#1C292C` | `#DCE5E2` | Bar capsules, panel cards, greeter login container |
| `on_surface` | `#E4ECE9` | `#14201E` | Primary clock, active widget labels, titles |
| `on_surface_variant` | `#A8B8B4` | `#40524E` | Secondary metadata, active window title, network rate |
| `primary` | `#91C8B9` | `#1E5C4E` | Active workspace pill, focused Umbriel border, key accents |
| `on_primary` | `#0E1618` | `#F2F7F5` | Foreground on primary controls and active tabs |
| `secondary` | `#A9BDB8` | `#435D57` | Occupied workspace indicators, RAM glyph |
| `tertiary` | `#D8BD86` | `#785819` | Caution accents (low battery, temp, privacy active) |
| `error` | `#E6A1A1` | `#A94446` | Critical/urgent indicators and muted-audio alerts |
| `outline_variant` | `#344946` | `#A3B5B0` | `1 px` capsule/panel/card hairlines and unfocused borders |
| `hover` / `on_hover` | `#2B3F42` / `#E8F0ED` | `#CBD8D4` / `#111C1A` | Interactive row/tile fill and label |

### Verified WCAG 2.2 Contrast Ratios (`MineralJade`)

- **Dark Mode**: `on_surface / surface = 15.08:1`, `on_surface / surface_container = 12.46:1`, `on_surface_variant / surface_container = 7.26:1`, `on_primary / primary = 9.74:1`, `primary / surface = 9.64:1`, composited `on_surface_variant` on `0.96` translucent `surface_container` over `#FFFFFF = 6.45:1`, `primary` vs `outline_variant = 5.10:1`.
- **Light Mode**: `on_surface / surface = 14.92:1`, `on_surface / surface_container = 13.03:1`, `on_surface_variant / surface_container = 6.45:1`, `on_primary / primary = 7.20:1`, `tertiary / surface_container = 5.10:1`, `error / surface_container = 4.54:1`, `primary` vs `outline_variant = 3.63:1`.
- **Curated Secondary Palettes**: `Glacier` (coastal basalt & pale slate blue `#9BBBD1`) and `AurumSlate` (obsidian graphite & warm limestone `#C7B892`) are installed under `~/.config/noctalia/palettes/` for optional live previewing.

---

## 3. Adaptive Top Bar & Panel Behavior

- **Left lane (`start`)**:
  - `launcher`: Monochrome NixOS snowflake SVG (`pkgs.nixos-icons`), colorized cleanly (`primary`); left-click toggles launcher, right-click opens wallpaper picker.
  - `workspaces`: Pill-only switcher (`style = "regular"`, `show_labels = false`, `hide_when_empty = true`, `focused_output_only = true`); focused workspace `2.2x` pill (`#91C8B9`), occupied dots `0.8x` (`#A9BDB8`).
  - `taskbar`: Active-workspace only, grouped single-icon per running app (`group_by_workspace = true`, `only_active_workspace = true`, `pinned = []`).
  - `active_window`: Displayed cleanly (`text_only`, max `220 px`, scroll on hover) on external ultrawide displays (`HDMI-A-1`); omitted on `eDP-1` to preserve ~50% open negative space on the laptop display.
- **Center lane (`center`)**: `sysmon_ram` (`ram_used` GiB, click opens Control Center System tab, right-click launches Mission Center), anchored `clock` (`{:%H:%M}  {:%a %d %b}`, opens Calendar tab), and `weather` (configurable user preference in [`home/minhqng/preferences.nix`](../home/minhqng/preferences.nix) independent of system timezone, without IP geolocation, `metric` units).
- **Right lane (`end`)**: `privacy` (`hide_inactive = true`), collapsible `tray` drawer (`drawer = true`), `group:net_io` (`net_rx` + `net_tx` compact rates on ultrawide; single `sysmon_rx` on `eDP-1`), `group:connectivity` (`network` icon + auto-hiding `bluetooth` + `volume` icon), `battery`, `notifications` (bell + right-click DND toggle), and `control-center` (`adjustments-horizontal` icon; right-click opens session menu).
- **Panels, Notifications & OSD**: Built-in panels (`launcher`, `clipboard`, `control-center`, `wallpaper`, `session`) use `floating` placement (`"auto"` + `open_near_click_* = true` for bar-anchored panels; `"center"` for launcher/clipboard/session) so transparent bar capsules (`background_opacity = 0.0`) do not strip outer panel backdrops, borders, shadows, or compositor blur. Toasts anchor top-right (`top_right`, `follow_focused_output = true`, `newest_on_edge = true`); OSD popups anchor bottom-center (`bottom_center`, `follow_focused_output = true`) away from top-bar capsules and notification stacks.

---

## 4. Curated Static Wallpaper Collection

Stored as bit-exact lossless WebP (`assets/wallpapers/{edp-1,hdmi-a-1}/`) using native aspect ratios (`3072x1920` for `eDP-1` and `3440x1440` for `HDMI-A-1`) with floating-point atmospheric gradients and dark upper scrims (`top48_max_rgb <= 47`) to maintain top capsule readability without runtime shader overhead:

1. **`01-mineral.webp`** *(Default desktop, lockscreen & greeter)*: Deep obsidian slate field rising into layered celadon-jade mineral contour seams across the lower canvas.
2. **`02-stillwater.webp`**: Serene misty dusk horizon separating deep basalt water reflections from tranquil upper negative space.
3. **`03-monolith.webp`**: Swiss oblique architectural planes with a muted limestone-jade rim highlight and quiet matte surfaces behind terminals and editors.

---

## 5. Multi-Monitor Scrolling Ergonomics, Greeter & Research Notes

- **Multi-monitor calibration (`umbriel`)**: `eDP-1` (`BOE 0x09D5`, `3072x1920@60.001`, scale `1.5`, logical `2048x1280` at `[0, 0]`) sits left of `"ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353"` (`3440x1440@99.982`, scale `1.0` at `[2048, 0]`) matching live EDID modes cleanly without cursor discontinuity.
- **Scrolling workflow**: `default_extent_fraction = 0.5`, `extent_presets = [ 0.333, 0.5, 0.667 ]`, `center_focused = "on_overflow"`, `center_underfull_strip = true`, paired with smooth `cubic-bezier(0.2, 0.0, 0.0, 1.0)` `160–180 ms` motion (`windows_drag.physics = false`, `dim_unfocused.enabled = false`).
- **Lockscreen & Greeter cohesion**: Both `[lockscreen]` / `[lockscreen_widgets]` and `noctalia-greeter 1.7.1` share Mineral Jade dark tones, `Inter`, `corner_radius_scale = 1.6`, `01-mineral.webp`, hidden brand chrome (`hide_logo = true`, `scheme_selector_position = "hidden"`), pre-selected `minhqng` + `Umbriel`, and synchronized `[output]` coordinates/refresh rates (`eDP-1:60`, `HDMI-A-1:100`).
- **Rejected alternatives**: Rejected DankMaterialShell, Waybar, Rofi/Fuzzel, Stylix (duplicate styling layers/daemons violating single-ownership invariants), runtime GPU film-grain shaders (added per-frame GPU work), translucent floating bar chrome blur behind empty bar lanes, and per-app floating rules for Chromium/Electron apps whose `app_id` varies outside pinned packages.
