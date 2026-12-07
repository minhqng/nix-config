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
}
