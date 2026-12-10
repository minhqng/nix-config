{ pkgs, ... }:

# Typography: one primary family per role, then an explicit, generated fallback chain that
# reaches every script Noto covers, extended CJK (Ext. B-J), maths, symbols and finally
# Unifont / Last Resort. See docs/fonts.md for the rationale and the Windows import flow.
let
  defaultFonts = {
    sansSerif = [
      "Inter"
      "Noto Sans"
    ];
    serif = [ "Noto Serif" ];
    monospace = [
      "JetBrains Mono"
      "Noto Sans Mono"
      # Powerline / Nerd Font icons (Private Use Area) for terminals and editors.
      "Symbols Nerd Font Mono"
    ];
    emoji = [ "Noto Color Emoji" ];
  };

  # Microsoft fonts imported by `import-windows-fonts` (they never enter the store or Git;
  # without them these rules match nothing).
  #  - Embedded bitmaps off: Calibri, Cambria, Courier New, Lucida Console, MS Gothic and
  #    SimSun carry bitmap strikes for small sizes, which FreeType would draw instead of
  #    the outlines (the jagged-Calibri effect). Noto Color Emoji needs its bitmaps, so
  #    this is limited to the imported files.
  #  - Their own TrueType hinting (hintfull, no autohinter): these fonts were hinted by
  #    hand for ClearType; FreeType's v40 interpreter applies it vertically, as DirectWrite
  #    does, which keeps stems and x-heights crisp at 1x (the 109 ppi external display).
  #    Everything else keeps the global light hinting.
  #  - Aptos Display also names itself "Aptos" (typographic family) at the same weight as
  #    the text face, so a document in Aptos could get the headline cut. Scanned with only
  #    its own family name, "Aptos" always means the text face.
  # Installed as conf.d/60-*, after NixOS's 53-no-bitmaps.conf, which turns embedded
  # bitmaps on for every font (fonts.fontconfig.useEmbeddedBitmaps, default true) and
  # would otherwise win over local.conf (51).
  microsoftFontsConf = pkgs.writeTextDir "etc/fonts/conf.d/60-microsoft-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <match target="scan">
        <test name="family"><string>Aptos Display</string></test>
        <edit name="family" mode="assign_replace"><string>Aptos Display</string></edit>
        <edit name="familylang" mode="assign_replace"><string>en</string></edit>
      </match>
      <match target="font">
        <test name="file" compare="contains"><string>/.local/share/fonts/windows/</string></test>
        <edit name="embeddedbitmap" mode="assign"><bool>false</bool></edit>
        <edit name="hintstyle" mode="assign"><const>hintfull</const></edit>
        <edit name="autohint" mode="assign"><bool>false</bool></edit>
      </match>
    </fontconfig>
  '';

  fallbackConf = pkgs.callPackage ../../../pkgs/fontconfig-fallback {
    inherit defaultFonts;
    notoPackages = [ pkgs.noto-fonts ];
    cjkDefault = "SC";
    tailFamilies = [
      # Han characters beyond Noto CJK (CJK Unified Ideographs Ext. B-J, compatibility).
      "Plangothic P1"
      "Plangothic P2"
      "Jigmo"
      "Jigmo2"
      "Jigmo3"
      "BabelStone Han"
      # Mathematics and technical symbols.
      "STIX Two Math"
      "JuliaMono"
      "DejaVu Sans"
      "Quivira"
      # Every remaining assigned code point (BMP + SMP), then a block-identifying glyph
      # instead of an anonymous box for anything still missing.
      "Unifont"
      "Unifont Upper"
      "Last Resort High-Efficiency"
    ];
  };
in
{
  # Exposed for the typography check in tests/.
  system.build.fontconfigFallback = fallbackConf;

  fonts = {
    # Curated list below instead of NixOS' small default set.
    enableDefaultPackages = false;
    # /run/current-system/sw/share/X11/fonts for X11-era apps that scan font directories.
    fontDir.enable = true;

    packages = with pkgs; [
      # Interface, reading and code
      inter
      jetbrains-mono
      nerd-fonts.jetbrains-mono # "JetBrainsMono Nerd Font Mono": terminal, editor, shell telemetry
      fira-code # Dux Shell's default monospace family
      material-symbols # Dux Shell / greeter icon font
      nerd-fonts.symbols-only

      # Pan-Unicode coverage
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      plangothic
      jigmo
      babelstone-han
      unifont.out # OpenType builds of Unifont, Unifont Upper (the bitmap PCFs are rejected)
      last-resort
      quivira

      # Mathematics and scholarly typesetting
      stix-two
      libertinus
      newcomputermodern
      lmmath
      fira-math
      julia-mono
      junicode

      # Extended Latin/IPA, African and South Asian scripts (SIL)
      charis
      doulos-sil
      gentium
      andika
      scheherazade-new
      annapurna-sil
      amiri

      # Metric-compatible substitutes for Microsoft Office core fonts (used until the
      # licensed originals are imported with `import-windows-fonts`)
      liberation_ttf # Arial, Times New Roman, Courier New
      carlito # Calibri
      caladea # Cambria
      gelasio # Georgia
      dejavu_fonts
    ];

    fontconfig = {
      enable = true;
      inherit defaultFonts;
      # HiDPI panel: grayscale anti-aliasing with light hinting renders cleanest and avoids
      # colour fringes on rotated or scaled surfaces (screencasts, the presentation mirror).
      antialias = true;
      subpixel.rgba = "none";
      hinting = {
        enable = true;
        style = "slight";
      };
      # Bitmap PCF duplicates (Unifont) would otherwise be picked at small pixel sizes.
      allowBitmaps = false;
      # The NixOS module's own mechanism for conf.d files (internal option, used by its
      # font packages); a priority after 53 is what the Microsoft rules need.
      confPackages = [ microsoftFontsConf ];
      localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <include ignore_missing="no">${fallbackConf}</include>
        </fontconfig>
      '';
    };
  };
}
