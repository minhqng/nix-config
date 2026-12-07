{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];

  # Keep Secure Boot signing inactive until firmware keys are enrolled via docs/runbooks/secure-boot.md.
  boot.lanzaboote = {
    enable = lib.mkDefault false;
    pkiBundle = "/var/lib/sbctl";
  };

  boot.loader.systemd-boot.enable = lib.mkIf config.boot.lanzaboote.enable (lib.mkForce false);

  environment.systemPackages = with pkgs; [
    sbctl
  ];
}
