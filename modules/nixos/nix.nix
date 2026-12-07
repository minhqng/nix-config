{ inputs, ... }:

{
  imports = [
    inputs.nix-index-database.nixosModules.nix-index
  ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      auto-optimise-store = true;

      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://cache.numtide.com"
      ];

      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };

    registry = {
      nixpkgs.flake = inputs.nixpkgs;
      agents.flake = inputs.llm-agents;
    };

    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

    gc.automatic = false;
  };

  # Minimal dynamic linker shim for unmodified upstream Linux binaries; keep global LD_LIBRARY_PATH unset.
  programs.nix-ld.enable = true;
}
