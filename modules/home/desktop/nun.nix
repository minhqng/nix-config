{ inputs, ... }:

{
  imports = [
    inputs.umbriel.homeModules.default
    inputs.noctalia.homeModules.default
    inputs.luciole.homeModules.default
    ./nun/noctalia.nix
    ./nun/umbriel.nix
    ./nun/luciole.nix
    ./nun/state-sync.nix
  ];

  # Ghostty stays Home Manager-owned; NUN pairs 0.92 opacity with Umbriel's native ext_background_effect_v1 blur.
  programs.ghostty.settings = {
    background-opacity = 0.92;
    background-blur = true;
  };
}
