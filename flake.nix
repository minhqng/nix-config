{
  description = "minhqng's NixOS workstation: niri + Dux Modular Shell on nixos-unstable";

  inputs = {
    # Rolling channel. Hydra only advances nixos-unstable after the release-critical
    # NixOS tests pass, which is the first reliability gate for every update.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Home Manager master tracks nixos-unstable; sharing nixpkgs keeps one package set.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Weekly prebuilt nix-index database: command-not-found and `comma` for a flake-only system.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The "nixos-chase" Plymouth splash (pkgs/boot-splash). Source only: its
    # package is built with this nixpkgs, so the flake's own inputs never enter the lock.
    nix-packages = {
      url = "github:DanielTallon/nix-packages";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;

      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      localPackages = import ./pkgs { inherit pkgs; };
      # The helper tools plus the drop-in updates of nixpkgs packages (fcitx5-lotus, Dux)
      # and Ghostty with its patch.
      # claude-code is unfree: plain legacyPackages refuses to evaluate it, so it is built only
      # through the host's nixpkgs, which allows it by name (modules/nixos/core/nixpkgs.nix).
      packages =
        localPackages.workstation
        // removeAttrs localPackages [
          "workstation"
          "claude-code"
        ];
    in
    {
      nixosConfigurations.inspiron-7620 = lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/inspiron-7620 ];
      };

      # Repository-local packages (helper tools); consumed by the host through this overlay.
      overlays.default =
        final: prev:
        import ./pkgs {
          pkgs = final;
          inherit prev;
        };

      packages.${system} = packages;

      formatter.${system} = pkgs.nixfmt-tree;

      checks.${system} = import ./tests {
        inherit
          inputs
          lib
          pkgs
          self
          ;
      };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          nixfmt-tree
          nixfmt
          nixd
          statix
          deadnix
          shellcheck
          actionlint
          gitleaks
          nvd
          nix-diff
          nix-output-monitor
          mcp-nixos
        ];
      };
    };
}
