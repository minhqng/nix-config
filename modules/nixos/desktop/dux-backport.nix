{ lib, modulesPath, ... }:

# The NixOS modules that go with the Dux 2.2 packages in pkgs/dux: 2.2 runs every
# application on dux-qt-runtime, so the shell, calendar and greeter modules stop putting
# Quickshell on the system and on their PATH, and Dux Edit gets its module. Copied from
# nixpkgs at the head commits of the pull requests named in pkgs/dux (dux-backport/*.nix):
# the shell, calendar and greeter modules are nixpkgs master's 2.2 modules, which 2.2.1
# keeps as they are.
#
# Self-retiring: nixpkgs' own module replaces each copy as soon as the pinned nixpkgs'
# module no longer runs Quickshell or, for Dux Edit, exists at all. Every 2.1 module reads
# its `quickshell.package` option and none from 2.2 on has one, which stays true after
# nixpkgs drops 2.2's notes about the removed option.
let
  upstream = path: "${modulesPath}/${path}";
  dropsQuickshell =
    path:
    builtins.pathExists (upstream path)
    && !lib.hasInfix "quickshell.package" (builtins.readFile (upstream path));

  backports = lib.filter (m: !m.upstreamReady) [
    {
      path = "programs/wayland/dux-shell.nix";
      copy = ./dux-backport/dux-shell.nix;
      upstreamReady = dropsQuickshell "programs/wayland/dux-shell.nix";
    }
    {
      path = "programs/dux-calendar.nix";
      copy = ./dux-backport/dux-calendar.nix;
      upstreamReady = dropsQuickshell "programs/dux-calendar.nix";
    }
    {
      path = "services/display-managers/dux-greeter.nix";
      copy = ./dux-backport/dux-greeter.nix;
      upstreamReady = dropsQuickshell "services/display-managers/dux-greeter.nix";
    }
    {
      path = "programs/dux-edit.nix";
      copy = ./dux-backport/dux-edit.nix;
      upstreamReady = builtins.pathExists (upstream "programs/dux-edit.nix");
    }
  ];
in
{
  # A module that nixpkgs does not have yet has nothing to disable.
  disabledModules = map (m: m.path) (lib.filter (m: builtins.pathExists (upstream m.path)) backports);
  imports = map (m: m.copy) backports;

  warnings = lib.optional (backports == [ ]) (
    "nixpkgs now ships the Dux 2.2 NixOS modules: delete "
    + "modules/nixos/desktop/dux-backport.nix, dux-backport/ and its import in dux.nix."
  );
}
