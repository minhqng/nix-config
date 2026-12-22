{ inputs, lib, ... }:

{
  nixpkgs = {
    # Repository packages (pkgs.workstation.*) and the fcitx5-lotus and claude-code updates.
    overlays = [ inputs.self.overlays.default ];

    # Unfree software is allowed by name only, so nothing unfree arrives unnoticed.
    config.allowUnfreePredicate =
      pkg:
      builtins.elem (lib.getName pkg) [
        "brave-origin"
        "claude-code"
        "vscode"
        "zoom"
        "zoom-us"
      ];
  };
}
