# Fonts

## Defaults

| Role | Family | Fallback |
|---|---|---|
| Interface (sans-serif) | Inter | Noto Sans, then every script (below) |
| Reading (serif) | Noto Serif | Noto Serif script families, then sans |
| Code (monospace) | JetBrains Mono | Noto Sans Mono, Symbols Nerd Font Mono (Powerline/Nerd icons), then sans |
| Emoji | Noto Color Emoji | |

Dux Shell, GTK (dconf) and Qt (qt5ct/qt6ct) use Inter for the interface. Ghostty, VS Code,
Dux's monospace text and GTK's monospace setting use **JetBrainsMono Nerd Font Mono**:
JetBrains Mono with the Nerd Font icons built in at single-cell width, so prompt and
fastfetch icons line up in the grid. The fontconfig `monospace` default stays JetBrains
Mono with Symbols Nerd Font Mono as the icon fallback (same glyphs).

## Coverage

| Need | Fonts |
|---|---|
| Latin, Vietnamese, Greek, Cyrillic | Inter, Noto Sans/Serif, Charis SIL, Gentium, Andika, Doulos SIL |
| Every other modern and historic script Noto covers (Arabic, Hebrew, Indic, SE Asian, African, Cherokee, Adlam, cuneiform, hieroglyphs …) | `noto-fonts` (all families, generated into the fallback order) |
| Chinese, Japanese, Korean | Noto Sans/Serif CJK with regional forms chosen by language (`lang=ja`, `ko`, `zh-tw`, `zh-hk` …); Simplified Chinese otherwise |
| Rare Han ideographs (Ext. B-J) | Plangothic P1/P2, Jigmo, BabelStone Han |
| Arabic typesetting | Amiri, Scheherazade New |
| Mathematics | Noto Sans Math, STIX Two, Libertinus, New Computer Modern, Latin Modern Math, Fira Math, JuliaMono |
| Scholarly/medieval | Junicode |
| Symbols | Noto Sans Symbols/Symbols 2, Noto Music, DejaVu Sans, Quivira |
| Office-metric substitutes | Liberation (Arial/Times/Courier metrics), Carlito (Calibri), Caladea (Cambria), Gelasio (Georgia) |
| Anything else | Unifont / Unifont Upper (every assigned code point), Last Resort (a glyph naming the block instead of a blank box) |

Imported Windows fonts (below) add the original Microsoft families when you need exact
document fidelity.

## Why a generated fallback order

fontconfig sorts candidates by character coverage, then family, then language. With only
the usual "prefer" lists, families such as Unifont and Last Resort, which cover *everything*,
regularly win over the proper Noto font for scripts the primary font lacks, so text shows in
a bitmap-style or placeholder face.
`pkgs/fontconfig-fallback` scans the installed Noto families at build time and writes a
*strong* alias list for each generic family (primary → emoji → Noto by group → CJK →
extensions → maths → Unifont → Last Resort), plus per-language rules for regional CJK
forms. NixOS includes it from `/etc/fonts/local.conf`.

The `fonts` check (`tests/fonts.nix`) queries the built system's real `/etc/fonts` for 31
characters across scripts and asserts the family chosen for each.

Check a character yourself:

```sh
fc-match 'sans-serif:charset=1ec7'          # ệ  → Inter
fc-match 'sans-serif:charset=4e00:lang=ja'  # 一 → Noto Sans CJK JP
```

## Importing your Windows fonts

Fonts installed with Windows (Segoe UI, Calibri, Cambria, Times New Roman, Arial, SimSun,
Yu Gothic, Malgun Gothic …) are licensed for use with your Windows licence on this device.
They may be used here, but must not be redistributed: they are never added to this
repository, the Nix store, or anything that is published.

```sh
import-windows-fonts --from-windows      # mount Windows read-only, copy, unmount
import-windows-fonts ~/Downloads/fonts   # or any folder(s) of .ttf/.ttc/.otf/.otc
import-windows-fonts --list              # families imported
import-windows-fonts --remove            # delete them all
```

- Files are copied (not linked) to `~/.local/share/fonts/windows`, because ONLYOFFICE
  ignores symlinked fonts; re-running skips identical files.
- `--from-windows` mounts the partition labelled `WIN_OS` **read-only** through udisks
  (safe even if Windows was hibernated by Fast Startup) and unmounts it afterwards. It never
  writes to Windows.
- The directory is part of `/home`, so your local snapshots and private backups include it.
- `.gitignore` rejects font files in this repository as a safety net.
- Restart applications after importing; ONLYOFFICE rebuilds its font cache on start.

With imported fonts present, documents that name Calibri or Cambria use the originals;
without them, Carlito and Caladea substitute with identical metrics, so layout and
pagination are unchanged.

Checking an import (both should name the Microsoft file, not a substitute):

```sh
fc-match -f '%{family[0]} %{file}\n' Calibri 'Times New Roman' Cambria 'Segoe UI'
grep -o '\["Calibri",[^]]*' ~/.local/share/onlyoffice/desktopeditors/data/fonts/AllFonts.js
```

ONLYOFFICE indexes `~/.local/share/fonts` itself (its `AllFonts.js`, rebuilt when the
font files change); fonts appear in its font list after a restart.

**Aptos**, the Office 365 default since 2023, is not part of `C:\Windows\Fonts` (Office
downloads it on demand), so it falls back to Inter with different metrics. For exact
layout of such documents, download the Aptos family from Microsoft and import that folder
the same way.
