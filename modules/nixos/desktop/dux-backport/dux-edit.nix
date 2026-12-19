# Vendored from nixpkgs (pull request 604582, 410e8d78) until the pinned nixpkgs ships it; see ../dux-backport.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.dux-edit;
in
{
  options.programs.dux-edit = {
    enable = lib.mkEnableOption ''
      Dux Edit, a text and document editor for Wayland.

      By default, the module enables Polkit and the setuid `pkexec` wrapper
      to open and save files as an administrator.
      Set {option}`security.polkit.enablePkexecWrapper` to `false` to disable the wrapper'';

    package = lib.mkPackageOption pkgs "dux-edit" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    security.polkit = {
      enable = lib.mkDefault true;
      enablePkexecWrapper = lib.mkDefault true;
    };
  };

  meta.teams = [ lib.teams.duxlabs ];
}
