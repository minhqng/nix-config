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

---

## 6. Mineral Jade — Atelier Terminal Design System (`Ghostty` & `Fastfetch`)

### Design Intent & Cross-Desktop Exception

The terminal surface extends Mineral Jade with quiet editorial clarity, balanced optical padding, native Monospace Nerd Font rhythm, and zero unnecessary chrome.

- **Sole Home Manager ownership**: [`modules/home/terminal.nix`](../modules/home/terminal.nix) owns Ghostty configuration and [`modules/home/fastfetch.nix`](../modules/home/fastfetch.nix) owns Fastfetch profiles, logos, and wrappers. `programs.noctalia.settings.theme.templates.builtin_ids` remains `[ "luciole" ]` so mutable Noctalia runtime templates never overwrite `~/.config/ghostty/config`. Because generated themes use `mineral-jade-{dark,light}`, `glacier-{dark,light}`, and `aurum-slate-{dark,light}`, any pre-existing mutable `~/.config/ghostty/themes/noctalia` file cannot collide with Home Manager theme names.
- **Deliberate NUN/GNOME exception**: Ghostty visual identity is shared between NUN and GNOME as an application-level exception to NUN-only styling, while desktop services (`umbriel`, `noctalia`, `luciole`, desktop-state sync) remain strictly isolated from GNOME. Desktop surface tuning diverges intentionally in [`modules/home/desktop/nun.nix`](../modules/home/desktop/nun.nix) vs [`modules/home/desktop/gnome.nix`](../modules/home/desktop/gnome.nix):
  - **NUN**: `background-opacity = 0.92`, `background-blur = true` (paired with Umbriel's native dual-pass blur `passes = 2, radius = 4, brightness = 0.92, contrast = 0.94, saturation = 1.08`).
  - **GNOME**: `background-opacity = 0.96`, `background-blur = false` (Mutter has no background blur; `0.96` preserves crisp AA/AAA readability even over pitch black/white application windows without forcing harsh `1.0` opacity).
- **Zero prompt intrusion**: [`modules/home/starship.toml`](../modules/home/starship.toml) stays unmodified, and interactive shell welcome banners default off (`atelier.fastfetch.welcome.enable = false`).

### Typography, Geometry & Compositor Protocol Findings

- **Font metrics**: `JetBrainsMono Nerd Font Mono` (`11 pt` regular) reports `upem = 1000`, `asc = 1020`, `desc = -300`, `gap = 0` (`1.320em` native cell height). Native metrics are retained (`adjust-cell-height` unset); UI window titles use `Inter` (`window-title-font-family = "Inter"`).
- **Padding & framing**: `window-padding-x = 14`, `window-padding-y = 10`, `window-padding-balance = true`, `window-padding-color = "background"`, `window-decoration = "auto"`. On `eDP-1` (`3072x1920 @ 1.50x`, Umbriel `0.5` extent), Ghostty renders at `[tile 1004x1215]` (`61 × 111` cells), negotiating `org_kde_kwin_server_decoration` mode `2` (border-only SSD on NUN) and native libadwaita headerbars on GNOME. The `com.mitchellh.ghostty.scratchpad` rule remains intact (`[float 1475x844+286+237]`, centered 72% × 68%).
- **Wayland `ext_background_effect_v1` requirement**: `WAYLAND_DEBUG=1` tracing on `Ghostty 1.4.0` + `Umbriel 0.1.0` confirmed that GTK 4 binds `ext_background_effect_manager_v1` unconditionally and creates `ext_background_effect_surface_v1`. When `background-blur = false`, Ghostty commits an empty blur region, which Umbriel interprets as opting **out** of blur even if `window_rule = [ { blur = true; } ]` matches. Setting `background-blur = true` in [`modules/home/desktop/nun.nix`](../modules/home/desktop/nun.nix) triggers `set_blur_region(wl_region#...)`, engaging Umbriel's compositor blur cleanly without changing global blur strength.
- **Navigation & input**: `cursor-style = "block"`, `cursor-style-blink = false`, `shell-integration = "detect"`, `shell-integration-features = "no-cursor"`, `mouse-hide-while-typing = true`, `confirm-close-surface = true`, `scrollback-limit-bytes = 33554432` (`32 MiB`), `background-opacity-cells = false` (preserves opaque editor/tmux/TUI cell backgrounds), `unfocused-split-opacity = 0.94`, and `minimum-contrast = 1.1`. Because GNOME Mutter intercepts `Ctrl+Alt+Arrow` for workspace switching, non-destructive `ctrl+alt+h/j/k/l=goto_split:...` bindings are added alongside default Ghostty keybinds.

### Palette System & Verified Contrast Audit (`6` Theme Variants)

All six Ghostty themes are generated directly from [`assets/theme/mineral-jade.nix`](../assets/theme/mineral-jade.nix) (`{mineral-jade,glacier,aurum-slate}-{dark,light}`) with native appearance switching (`theme = "light:${selectedPalette}-light,dark:${selectedPalette}-dark"`):

| Theme Variant | Nominal `fg/bg` | `0.92` + Wallpaper / Light Rep | `0.92` + Worst (`#FFF` / `#000`) | `0.96` + Worst (`#FFF` / `#000`) | Cursor (`text/fill`) | Selection (`fg/bg`) |
|---|---|---|---|---|---|---|
| `mineral-jade-dark` *(default)* | `15.08:1` | `14.68:1` *(over `#284043`)* | `12.16:1` | `13.72:1` | `9.74:1` | `9.57:1` |
| `mineral-jade-light` | `14.92:1` | `14.79:1` *(over `#DCE2E0`)* | `12.53:1` | `13.63:1` | `7.20:1` | `11.88:1` |
| `glacier-dark` | `15.10:1` | `14.71:1` | `12.20:1` | `13.76:1` | `9.05:1` | `10.53:1` |
| `glacier-light` | `15.15:1` | `15.01:1` | `12.72:1` | `13.84:1` | `7.58:1` | `12.14:1` |
| `aurum-slate-dark` | `15.16:1` | `14.76:1` | `12.25:1` | `13.85:1` | `9.29:1` | `10.45:1` |
| `aurum-slate-light` | `15.10:1` | `14.94:1` | `12.68:1` | `13.80:1` | `7.26:1` | `12.03:1` |

- **Semantic ANSI coverage**: On all three dark themes, ANSI indices `1..7` and `9..15` exceed `8.20:1` against wallpaper blur and stay `>= 6.79:1` even composited at `0.92` over `#FFFFFF`. Intentional restrained tokens: `p0` matches surface containers (`1.17–1.21:1` dark), and `p8` (`brightBlack`) measures `2.93–3.04:1` nominal on dark palettes for quiet comments and subtle punctuation. On light themes at `0.96` (GNOME) over worst-case `#000000`, `mineral-jade-light` maintains `>= 4.75:1` across all chromatic indices (`1..7`, `9..15`); over dark wallpaper `#284043` at `0.92`, `mineral-jade-light` foreground hits `12.81:1` (`red 4.92:1`, `p8 4.52:1`).
- **`minimum-contrast = 1.1`**: Since the lowest intentional ANSI ratio is `1.17:1` (`glacier-dark` / `aurum-slate-dark` `p0`), `1.1` avoids shifting any authored palette or dimmed comment color while guarding against zero-contrast text if a misbehaving TUI paints matching surface hexes.

### Mineral Flake Emblem & Fastfetch System Telemetry

- **Original emblems** ([`assets/terminal/mineral-flake.txt`](../assets/terminal/mineral-flake.txt), `25 × 13` + `MINHQNG` / `NIX INFRA`; [`assets/terminal/mineral-flake-compact.txt`](../assets/terminal/mineral-flake-compact.txt), `15 × 9` + `MINHQNG`): Hexagonal crystalline NixOS geometry faceted purely with native Block Elements (`▗▖▝▘▙▛▜▟▀▄█`) plus crystalline diamond cores (`◆`/`◈`). Font `cmap` inspection proved diagonal triangles (`◢◣◤◥`) fall back out of `JetBrainsMono Nerd Font Mono`, so pure block-element geometry was chosen for sub-pixel-clean cell alignment across scales.
- **Responsive layout family** (`ff` wrapper + `fastfetch`):

| Mode | Trigger (`ff` / `fastfetch`) | Logo | Key Col / Width | Measured `max_visible_len` | `hyperfine` Median / p95 (`30` runs) |
|---|---|---|---|---|---|
| `Signature` | `fastfetch` / `ff` (`>= 90` cols) | `mineral-flake` (`25 × 13`) | `12` (`config.jsonc`) | `89` cols | `184.8 ms` / `209.0 ms` (`42.4 MiB` RSS) |
| `Compact` | `ff` (`68–89` cols) / `--compact` | `mineral-flake-compact` (`15 × 9`) | `9` (`compact.jsonc`) | `65` cols | `81.4 ms` / `99.1 ms` (`16.9 MiB` RSS) |
| `Narrow` | `ff` (`< 68` cols) / `--narrow` | Header emblem (`◆ MINHQNG`) | `9` (`narrow.jsonc`) | `46` cols | `79.2 ms` / `94.0 ms` (`16.9 MiB` RSS) |
| `Plain` | Pipe / `NO_COLOR` / `TERM=dumb` / `--plain` | None | `10` (`plain.jsonc`) | `58` cols | `178.4 ms` / `191.3 ms` (`42.4 MiB` RSS) |
| `Full` | `fffull` / `ff --full` | `mineral-flake` (`none` `< 90` cols) | `12` (`full.jsonc`) | `111` cols *(with logo)* / `80` cols *(none)* | `221.6 ms` / `233.1 ms` (`42.4 MiB` RSS) |

- **Benchmark insight (`nix-store --query --hash`)**: Upstream Fastfetch `baseline-default` measured `175.3 ms` median / `206.7 ms` p95 (`42.4 MiB` RSS) because native `packages` invokes `nix-store --query --hash` twice (~`103 ms` / `+25.5 MiB` overhead). `Compact` and `Narrow` omit `packages` to stay `< 100 ms` p95 in split panes (`bash -i -c exit` stays `29.9 ms` median / `32.1 ms` p95 with `welcome = false`), while `Signature`, `Plain`, and `Full` retain native Nix system/user package counts cleanly without custom wrapper scrapers. `TerminalTheme` is intentionally excluded (upstream probes OSC with a `~1 s` timeout when unsupported).

### Preferences, Usage & Recovery

- **Declarative palette & welcome toggles** in [`home/minhqng/preferences.nix`](../home/minhqng/preferences.nix):
  - `terminal.palette = "mineral-jade";` (`"mineral-jade"`, `"glacier"`, or `"aurum-slate"`) — applied to Ghostty's `light:${slug}-light,dark:${slug}-dark` selector. To pin dark or light permanently regardless of desktop appearance, override `programs.ghostty.settings.theme` explicitly.
  - `terminal.welcome = false;` — set `true` only if an automatic top-level local Ghostty welcome banner (`ff`) is desired on shell start.
- **Commands**: Run `ff` for terminal-width-adaptive daily inspection (`ff --compact`, `--narrow`, `--plain`, `--signature`, `--full` override explicitly) and `fffull` for hardware/thermal/storage/Wi-Fi/NixOS generation diagnostics.
- **Recovery if Noctalia UI alters Ghostty settings**: Leave Home Manager in control (`~/.config/ghostty/config` symlink stays read-only against runtime mutations). Remove any stale `[theme.templates]` `"ghostty"` entry in `~/.local/state/noctalia/settings.toml` (`builtin_ids = [ "luciole" ]` only) so Noctalia's state-sync does not emit unrelated template changes.
- **Rejected alternatives**: Setting opacity `0.90` on NUN (greater white-window chroma washout than `0.92`), opacity `0.94` (too faint to perceive backdrop blur), forcing `1.0` opacity on GNOME (unnecessary because `0.96` keeps red at `4.75:1` / primary `13.63:1` over `#000`), positive `adjust-cell-height` (native `1.320em` line spacing is already generous and keeps Box/Block seams touching seamlessly), `minimum-contrast >= 4.5` (washes out `brightBlack` comment hierarchy), and Fastfetch `TerminalTheme` (`~1 s` OSC timeout risk).
