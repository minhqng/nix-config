# Mineral Jade — Atelier Terminal Design System (`Ghostty` & `Fastfetch`)

**Design identity:** Mineral Jade  
**Philosophy:** Quiet precision. Organic geometry. Intentional interaction.

---

## 1. Design Intent & Declarative Ownership

The terminal surface uses Mineral Jade with quiet editorial clarity, balanced optical padding, native Monospace Nerd Font rhythm, and zero unnecessary chrome.

- **Sole Home Manager ownership**: [`modules/home/terminal.nix`](../modules/home/terminal.nix) owns Ghostty configuration and [`modules/home/fastfetch.nix`](../modules/home/fastfetch.nix) owns Fastfetch profiles, logos, and wrappers.
- **GNOME Mutter tuning**: GNOME Mutter provides no background blur, so Ghostty uses `background-opacity = 0.96` and `background-blur = false`. At `0.96`, text and chromatic ANSI indices maintain strong AA/AAA readability even over pitch black/white application windows without forcing harsh `1.0` opacity.
- **Zero prompt intrusion**: [`modules/home/starship.toml`](../modules/home/starship.toml) stays unmodified (`catppuccin-powerline` preset), and interactive shell welcome banners default off (`atelier.fastfetch.welcome.enable = false`).

---

## 2. Typography, Geometry & Input

- **Font metrics**: `JetBrainsMono Nerd Font Mono` (`11 pt` regular) reports `upem = 1000`, `asc = 1020`, `desc = -300`, `gap = 0` (`1.320em` native cell height). Native metrics are retained (`adjust-cell-height` unset); UI window titles use `Inter` (`window-title-font-family = "Inter"`).
- **Padding & framing**: `window-padding-x = 14`, `window-padding-y = 10`, `window-padding-balance = true`, `window-padding-color = "background"`, `window-decoration = "auto"` (native libadwaita headerbars on GNOME).
- **Navigation & input**: `cursor-style = "block"`, `cursor-style-blink = false`, `shell-integration = "detect"`, `shell-integration-features = "no-cursor"`, `mouse-hide-while-typing = true`, `confirm-close-surface = true`, `scrollback-limit-bytes = 33554432` (`32 MiB`), `background-opacity-cells = false` (preserves opaque editor/tmux/TUI cell backgrounds), `unfocused-split-opacity = 0.94`, and `minimum-contrast = 1.1`. Because GNOME Mutter intercepts `Ctrl+Alt+Arrow` for workspace switching, non-destructive `ctrl+alt+h/j/k/l=goto_split:...` bindings are added alongside default Ghostty keybinds.

---

## 3. Palette System & Verified Contrast Audit (`6` Theme Variants)

All six Ghostty themes are generated directly from [`assets/theme/mineral-jade.nix`](../assets/theme/mineral-jade.nix) (`{mineral-jade,glacier,aurum-slate}-{dark,light}`) with native appearance switching (`theme = "light:${selectedPalette}-light,dark:${selectedPalette}-dark"`):

| Theme Variant | Nominal `fg/bg` | `0.96` + Worst (`#FFF` / `#000`) | Cursor (`text/fill`) | Selection (`fg/bg`) |
|---|---|---|---|---|
| `mineral-jade-dark` *(default)* | `15.08:1` | `13.72:1` | `9.74:1` | `9.57:1` |
| `mineral-jade-light` | `14.92:1` | `13.63:1` | `7.20:1` | `11.88:1` |
| `glacier-dark` | `15.10:1` | `13.76:1` | `9.05:1` | `10.53:1` |
| `glacier-light` | `15.15:1` | `13.84:1` | `7.58:1` | `12.14:1` |
| `aurum-slate-dark` | `15.16:1` | `13.85:1` | `9.29:1` | `10.45:1` |
| `aurum-slate-light` | `15.10:1` | `13.80:1` | `7.26:1` | `12.03:1` |

- **Semantic ANSI coverage**: On light themes at `0.96` over worst-case `#000000`, `mineral-jade-light` maintains `>= 4.75:1` across all chromatic indices (`1..7`, `9..15`). Intentional restrained tokens: `p0` matches surface containers (`1.17–1.21:1` dark), and `p8` (`brightBlack`) measures `2.93–3.04:1` nominal on dark palettes for quiet comments and subtle punctuation.
- **`minimum-contrast = 1.1`**: Since the lowest intentional ANSI ratio is `1.17:1` (`glacier-dark` / `aurum-slate-dark` `p0`), `1.1` avoids shifting any authored palette or dimmed comment color while guarding against zero-contrast text if a misbehaving TUI paints matching surface hexes.

---

## 4. Mineral Flake Emblem & Fastfetch System Telemetry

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

---

## 5. Preferences & Usage

- **Declarative palette & welcome toggles** in [`home/minhqng/preferences.nix`](../home/minhqng/preferences.nix):
  - `terminal.palette = "mineral-jade";` (`"mineral-jade"`, `"glacier"`, or `"aurum-slate"`) — applied to Ghostty's `light:${slug}-light,dark:${slug}-dark` selector. To pin dark or light permanently regardless of desktop appearance, override `programs.ghostty.settings.theme` explicitly.
  - `terminal.welcome = false;` — set `true` only if an automatic top-level local Ghostty welcome banner (`ff`) is desired on shell start.
- **Commands**: Run `ff` for terminal-width-adaptive daily inspection (`ff --compact`, `--narrow`, `--plain`, `--signature`, `--full` override explicitly) and `fffull` for hardware/thermal/storage/Wi-Fi/NixOS generation diagnostics.
