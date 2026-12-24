{ osConfig, pkgs, ... }:

let
  palette = import ../../theme/mineral-jade.nix;

  # Fail the build, not the login, on a configuration niri would reject. The `dms/*.kdl`
  # includes are optional and absent in the sandbox; Dux creates them on first start.
  niriConfig =
    pkgs.runCommand "niri-config.kdl"
      {
        nativeBuildInputs = [ osConfig.programs.niri.package ];
      }
      ''
        mkdir -p validate
        cp --no-preserve=mode ${./niri.kdl} validate/config.kdl
        substituteInPlace validate/config.kdl \
          --replace-fail @cast@ '${palette.dark.champagne}' \
          --replace-fail @jade@ '${palette.dark.jade}' \
          --replace-fail @champagne@ '${palette.dark.champagne}'
        HOME=$PWD niri validate --config validate/config.kdl
        cp validate/config.kdl $out
      '';
in
{
  xdg.configFile."niri/config.kdl".source = niriConfig;
}
