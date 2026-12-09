{
  pkgs,
  lib,
  host,
}:

# Resolve single characters the way applications do when the primary font lacks them and
# assert which family renders each script. Uses the built system's own /etc/fonts (NixOS
# conf.d with the font directories, rendering rules and the generated fallback order in
# local.conf), so this tests exactly what the desktop sees.
let
  etcFonts = "${host.config.system.build.etc}/etc/fonts";

  # fontconfig pattern -> expected family ("!" prefix: must NOT resolve to that family)
  cases = {
    "sans-serif:charset=61" = "Inter"; # a
    "sans-serif:charset=1ec7" = "Inter"; # ệ (Vietnamese)
    "serif:charset=1ec7" = "Noto Serif";
    "monospace:charset=61" = "JetBrains Mono";
    "monospace:charset=f09b" = "Symbols Nerd Font Mono"; # Nerd Font icon (Font Awesome)
    "sans-serif:charset=1f600" = "Noto Color Emoji"; # 😀
    "sans-serif:charset=627" = "Noto Sans Arabic"; # ا
    "sans-serif:charset=5d0" = "Noto Sans Hebrew"; # א
    "sans-serif:charset=915" = "Noto Sans Devanagari"; # क
    "sans-serif:charset=b95" = "Noto Sans Tamil"; # க
    "sans-serif:charset=e01" = "Noto Sans Thai"; # ก
    "sans-serif:charset=1780" = "Noto Sans Khmer"; # ក
    "sans-serif:charset=10d0" = "Noto Sans Georgian"; # ა
    "sans-serif:charset=1200" = "Noto Sans Ethiopic"; # ሀ
    "sans-serif:charset=13a0" = "Noto Sans Cherokee"; # Ꭰ
    "sans-serif:charset=1e900" = "Noto Sans Adlam"; # 𞤀
    "sans-serif:charset=13000" = "Noto Sans Egyptian Hieroglyphs"; # 𓀀
    "sans-serif:charset=12000" = "Noto Sans Cuneiform"; # 𒀀
    "sans-serif:charset=4e00" = "Noto Sans CJK SC"; # 一
    "sans-serif:charset=4e00:lang=ja" = "Noto Sans CJK JP";
    "sans-serif:charset=4e00:lang=zh-tw" = "Noto Sans CJK TC";
    "sans-serif:charset=4e00:lang=zh-hk" = "Noto Sans CJK HK";
    "sans-serif:charset=ac00:lang=ko" = "Noto Sans CJK KR"; # 가
    "serif:charset=4e00" = "Noto Serif CJK SC";
    "serif:charset=4e00:lang=ja" = "Noto Serif CJK JP";
    "sans-serif:charset=1d49c" = "Noto Sans Math"; # 𝒜
    "sans-serif:charset=1d11e" = "Noto Music"; # 𝄞
    "sans-serif:charset=2a700" = "Plangothic P1"; # CJK Ext. C
    "sans-serif:charset=31350" = "!Last Resort High-Efficiency"; # CJK Ext. H
    "sans-serif:charset=2ebf0" = "!Last Resort High-Efficiency"; # CJK Ext. I
    "sans-serif:charset=10fffd" = "Last Resort High-Efficiency"; # nothing else covers it
  };

  checks = lib.concatStrings (
    lib.mapAttrsToList (pattern: family: ''
      check ${lib.escapeShellArg pattern} ${lib.escapeShellArg family}
    '') cases
  );
in
pkgs.runCommand "fonts-fallback" { nativeBuildInputs = [ pkgs.fontconfig.bin ]; } ''
  export HOME=$TMPDIR
  cat >$TMPDIR/fonts.conf <<EOF
  <?xml version="1.0"?>
  <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
  <fontconfig>
    <include ignore_missing="no">${etcFonts}/conf.d</include>
    <cachedir>$TMPDIR/cache</cachedir>
  </fontconfig>
  EOF
  # Relative includes (51-local.conf -> local.conf) resolve against FONTCONFIG_PATH.
  export FONTCONFIG_FILE=$TMPDIR/fonts.conf FONTCONFIG_PATH=${etcFonts}

  fail=0
  check() {
    local got
    got=$(fc-match --format '%{family[0]}' "$1")
    if [[ $2 == !* ]]; then
      if [[ $got == "''${2#!}" ]]; then
        echo "FAIL $1 -> $got (must not be ''${2#!})"; fail=1
      else
        echo "ok   $1 -> $got"
      fi
    elif [[ $got == "$2" ]]; then
      echo "ok   $1 -> $got"
    else
      echo "FAIL $1 -> $got (expected $2)"; fail=1
    fi
  }
  ${checks}
  [[ $fail == 0 ]]
  touch $out
''
