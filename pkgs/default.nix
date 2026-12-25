{
  pkgs,
  # Package set before this overlay; overrides of nixpkgs packages must start from it.
  prev ? pkgs,
}:

# Repository-local packages. Exposed as `pkgs.workstation.*` through overlays.default
# (plus the drop-in `fcitx5-lotus`, `claude-code`, `ghostty` and Dux overrides) and as flake
# `packages`.
let
  pythonProgram = pkgs.callPackage ./python-program.nix { };
  tileIcon = pkgs.callPackage ./tile-icon.nix { };

  local = {
    desktop-mode = pkgs.callPackage ./desktop-mode.nix { };
    display-mode = pkgs.callPackage ./display-mode { };
    emoji-picker = pkgs.callPackage ./emoji-picker { inherit tileIcon; };
    import-windows-fonts = pkgs.callPackage ./import-windows-fonts { };
    nm-connection-editor = pkgs.callPackage ./nm-connection-editor.nix { };
    removable-drives = pkgs.callPackage ./removable-drives { };
    screen-capture = pkgs.callPackage ./screen-capture { inherit tileIcon; };
    screen-record = pkgs.callPackage ./screen-record { inherit tileIcon; };
    showcase = pkgs.callPackage ./showcase {
      inherit pythonProgram tileIcon;
      inherit (local) desktop-mode;
    };
    terminal-power = pkgs.callPackage ./terminal-power { };
    touchpad-gestures = pkgs.callPackage ./touchpad-gestures { inherit pythonProgram; };
    window-snap = pkgs.callPackage ./window-snap { inherit pythonProgram; };
  };
in
{
  workstation = local;
  fcitx5-lotus = pkgs.callPackage ./fcitx5-lotus.nix { inherit (prev) fcitx5-lotus; };
  claude-code = pkgs.callPackage ./claude-code { inherit (prev) claude-code; };
  ghostty = pkgs.callPackage ./ghostty { inherit (prev) ghostty; };
}
// import ./dux {
  inherit (prev) lib;
  inherit pkgs prev;
}
