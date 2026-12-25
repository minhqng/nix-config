{
  lib,
  fcitx5-lotus,
  fetchFromGitHub,
  hicolor-icon-theme,
  qt6,
  wayland-scanner,
}:

# fcitx5-lotus 7.x: its native Wayland backend (zwp_virtual_keyboard_v1) fixes stuck-Shift
# and garbled-text bugs (7.0.1-7.0.3) that affect wlroots-style compositors such as niri.
# nixpkgs still carries 6.1.1. Build inputs mirror upstream's own nix/packages recipe
# (the Python settings GUI became a Qt Quick one in 7.0).
#
# Self-retiring: as soon as nixpkgs ships this version or newer, its package is used.
let
  version = "7.1.0";
in
if lib.versionAtLeast fcitx5-lotus.version version then
  lib.warn "nixpkgs now ships fcitx5-lotus ${version} or newer: delete pkgs/fcitx5-lotus.nix and its line in pkgs/default.nix." fcitx5-lotus
else
  fcitx5-lotus.overrideAttrs (old: {
    inherit version;

    src = fetchFromGitHub {
      owner = "LotusInputMethod";
      repo = "fcitx5-lotus";
      tag = "v${version}";
      hash = "sha256-p0I+qFVUXJNCxbnO1hh/+4uj/eVES4pt90D3qL2V14Y=";
    };

    nativeBuildInputs = old.nativeBuildInputs ++ [ wayland-scanner ];

    buildInputs = lib.filter (p: !(lib.hasPrefix "python3-" (p.name or ""))) old.buildInputs ++ [
      qt6.qtdeclarative
    ];

    preCheck = ''
      export NIXPKGS_QT6_QML_IMPORT_PATH=${qt6.qtdeclarative}/${qt6.qtbase.qtQmlPrefix}
    '';

    postFixup = ''
      wrapQtApp $out/bin/fcitx5-lotus-settings \
        --prefix XDG_DATA_DIRS : "${hicolor-icon-theme}/share"
    '';
  })
