{ osConfig, pkgs, ... }:

let
  # Fail the build, not the login, on a configuration niri would reject. The `dms/*.kdl`
  # includes are optional and absent in the sandbox; Dux creates them on first start.
  niriConfig =
    pkgs.runCommand "niri-config.kdl"
      {
        nativeBuildInputs = [ osConfig.programs.niri.package ];
      }
      ''
        mkdir -p validate
        cp ${./niri.kdl} validate/config.kdl
        HOME=$PWD niri validate --config validate/config.kdl
        cp ${./niri.kdl} $out
      '';
in
{
  xdg.configFile."niri/config.kdl".source = niriConfig;
}
