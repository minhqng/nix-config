{
  lib,
  pkgs,
  # Package set before the repository overlay: what the pinned nixpkgs itself ships.
  prev,
}:

# Dux 2.2.1 (Shell, Files, Calendar, Greeter, Search, GOP) with the shared Qt runtime that
# replaces Quickshell, and the two applications that 2.2 introduces: Dux Edit and Dux
# Icons. nixpkgs master has 2.2.0; 2.2.1, Dux Edit and Dux Icons are open pull requests
# (604588, 604582, 604590). These are their package files, built here against the pinned
# nixpkgs and its Qt: dux-qt-runtime uses private Qt APIs, so it must match the Qt the
# rest of the system uses, which rules out taking the packages from a newer nixpkgs.
#
# Self-retiring, package by package: as soon as the pinned nixpkgs ships a package at
# this version or newer, its own package is used. The NixOS modules that go with these
# packages are in modules/nixos/desktop/dux-backport.nix and retire the same way.
let
  names = [
    "dux-qt-runtime"
    "dux-shell"
    "dux-files"
    "dux-calendar"
    "dux-greeter"
    "dux-search"
    "dux-gop"
    "dux-edit"
    "dux-icons"
  ];

  # A scope, so the applications find this dux-qt-runtime also where no overlay applies
  # (the flake's `packages`).
  vendored = lib.makeScope pkgs.newScope (
    self: lib.genAttrs names (name: self.callPackage (./. + "/${name}.nix") { })
  );

  retired = name: prev ? ${name} && lib.versionAtLeast prev.${name}.version vendored.${name}.version;
  pick = name: if retired name then prev.${name} else vendored.${name};
in
# The names are fixed and only the values choose: an overlay's attribute names must not
# depend on packages it defines itself, which evaluating their versions would.
lib.genAttrs names pick
// {
  dux-shell =
    lib.warnIf (lib.all retired names)
      "nixpkgs now ships every Dux package in pkgs/dux at its version or newer: delete pkgs/dux/dux-*.nix and the choice between them in pkgs/dux/default.nix. The patch of Dux Files stays."
      (pick "dux-shell");

  # Selection checkboxes, which Dux Files has no setting for (2.2.1). Applied before the
  # interface is embedded into the program. Retires itself when the sources have the setting;
  # a release that the patch no longer fits fails the build here, instead of losing them.
  dux-files = (pick "dux-files").overrideAttrs (old: {
    postPatch = ''
      if grep -rq selectionCheckboxes dux-qml-common quickshell; then
        echo "Dux Files has selection checkboxes of its own: delete the patch in pkgs/dux."
      else
        patch -p1 <${./patches/dux-files-selection-checkboxes.patch}
      fi
    ''
    + old.postPatch or "";
  });
}
