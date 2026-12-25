{ inputs, lib, ... }:

{
  nixpkgs = {
    # Repository packages (pkgs.workstation.*), newer fcitx5-lotus, claude-code and Dux, and
    # Ghostty with a patch.
    overlays = [ inputs.self.overlays.default ];

    # Unfree software is allowed by name only, so nothing unfree arrives unnoticed.
    config.allowUnfreePredicate =
      pkg:
      builtins.elem (lib.getName pkg) [
        "claude-code"
        "vscode"
        "zoom"
      ];
  };
}
