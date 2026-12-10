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
