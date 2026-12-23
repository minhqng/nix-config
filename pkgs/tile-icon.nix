{
  lib,
  runCommand,
  writeText,
}:

# An application icon for the local tools: a line drawing on a tile, in Mineral Jade, like the
# tiles Dux Icons makes. It keeps an application's own artwork, but draws only a letter for a
# generic icon name.
{
  name,
  # SVG elements on a 24x24 grid, stroked.
  drawing,
}:

let
  palette = (import ../modules/theme/mineral-jade.nix).dark;
  svg = writeText "${name}.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
      <rect x="4" y="4" width="56" height="56" rx="16" fill="${palette.jade}"/>
      <g transform="translate(14 14) scale(1.5)" fill="none" stroke="${palette.onAccent}"
         stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        ${drawing}
      </g>
    </svg>
  '';
in
runCommand "${lib.strings.sanitizeDerivationName name}-icon" { } ''
  install -Dm444 ${svg} $out/share/icons/hicolor/scalable/apps/${name}.svg
''
