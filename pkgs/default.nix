{
  pkgs,
  # Package set before this overlay; overrides of nixpkgs packages must start from it.
  prev ? pkgs,
}:

# Repository-local packages. Exposed as `pkgs.workstation.*` through overlays.default
# (plus the drop-in `fcitx5-lotus` override) and as flake `packages`.
let
  local = {
    display-mode = pkgs.callPackage ./display-mode { };
    fcitx5-umlauts = pkgs.callPackage ./fcitx5-umlauts { };
    import-windows-fonts = pkgs.callPackage ./import-windows-fonts { };
    nm-connection-editor = pkgs.callPackage ./nm-connection-editor.nix { };
  };
in
{
  workstation = local;
  fcitx5-lotus = pkgs.callPackage ./fcitx5-lotus.nix { inherit (prev) fcitx5-lotus; };
}
