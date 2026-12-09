{
  lib,
  runCommand,
  bash,
  fontconfig,
  findutils,
  gnugrep,
  coreutils,
  libxml2,
  # Primary families per generic name: { sansSerif, serif, monospace, emoji }.
  defaultFonts,
  # Packages whose Noto families are scanned and ordered automatically.
  notoPackages,
  # Ordered specialist / last-resort families appended after all script fonts.
  tailFamilies,
  # Han region for untagged CJK text.
  cjkDefault ? "SC",
}:

let
  spec = runCommand "fontconfig-fallback-spec" { } ''
    mkdir -p $out
    printf '%s\n' ${lib.escapeShellArgs defaultFonts.sansSerif} > $out/sans
    printf '%s\n' ${lib.escapeShellArgs defaultFonts.serif} > $out/serif
    printf '%s\n' ${lib.escapeShellArgs defaultFonts.monospace} > $out/monospace
    printf '%s\n' ${lib.escapeShellArgs defaultFonts.emoji} > $out/emoji
    printf '%s\n' ${lib.escapeShellArgs tailFamilies} > $out/tail
    printf '%s\n' ${lib.escapeShellArgs (map (p: "${p}/share/fonts") notoPackages)} > $out/noto-dirs
    printf '%s\n' ${lib.escapeShellArg cjkDefault} > $out/cjk-default
  '';
in
runCommand "fontconfig-fallback.conf"
  {
    nativeBuildInputs = [
      bash
      fontconfig.bin
      findutils
      gnugrep
      coreutils
      libxml2.bin
    ];
    passthru = { inherit spec; };
  }
  ''
    bash ${./generate.sh} ${spec} $out
    # Fail the build on malformed XML instead of shipping a config fontconfig ignores.
    xmllint --noout $out
  ''
