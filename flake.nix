{
  description = "minhqng's personal Nix infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    luciole.url = "github:noctalia-dev/luciole/cachix";

    llm-agents.url = "github:numtide/llm-agents.nix";

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      treefmt-nix,
      ...
    }:
    let
      system = "x86_64-linux";

      pkgs = nixpkgs.legacyPackages.${system};

      treefmtEval = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;

      mkHost =
        modules:
        nixpkgs.lib.nixosSystem {
          inherit system modules;
          specialArgs = {
            inherit inputs;
          };
        };
    in
    {
      nixosConfigurations = {
        inspiron-7620 = mkHost [ ./hosts/inspiron-7620 ];
        inspiron-7620-nun = mkHost [
          ./hosts/inspiron-7620/common.nix
          ./profiles/desktop-nun.nix
        ];
        inspiron-7620-gnome = mkHost [
          ./hosts/inspiron-7620/common.nix
          ./profiles/desktop-gnome.nix
        ];
      };

      formatter.${system} = treefmtEval.config.build.wrapper;

      checks.${system} = {
        formatting = treefmtEval.config.build.check self;

        statix =
          pkgs.runCommand "statix-check"
            {
              nativeBuildInputs = [ pkgs.statix ];
            }
            ''
              statix check -u -i '*hardware-configuration.nix' ${self}
              touch $out
            '';

        deadnix =
          pkgs.runCommand "deadnix-check"
            {
              nativeBuildInputs = [ pkgs.deadnix ];
            }
            ''
              deadnix --fail --exclude hardware-configuration.nix ${self}
              touch $out
            '';

        umbriel-config =
          pkgs.runCommand "umbriel-config-validate"
            {
              nativeBuildInputs = [ inputs.umbriel.packages.${system}.default ];
            }
            ''
              umbriel config validate -c ${
                self.nixosConfigurations.inspiron-7620-nun.config.home-manager.users.minhqng.xdg.configFile."umbriel/config.toml".source
              }
              touch $out
            '';

        evaluation = import ./tests/evaluation.nix {
          inherit inputs pkgs self;
          inherit (nixpkgs) lib;
        };
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nixd
          nixfmt
          statix
          deadnix
          gitleaks
          shellcheck
          nix-diff
          actionlint
          treefmtEval.config.build.wrapper
        ];
      };
    };
}
