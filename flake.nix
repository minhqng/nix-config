{
  description = "minhqng's personal Nix infrastructure";

  inputs = {
    nixpkgs.url =
      "github:NixOS/nixpkgs/dd3cfcafd3168dacca0c76edcb40f60247041ade";
  };

  outputs = inputs@{ self, nixpkgs, ... }:
    {
      nixosConfigurations.inspiron-7620 =
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";

          specialArgs = {
            inherit inputs;
          };

          modules = [
            ./hosts/inspiron-7620

            {
              system.configurationRevision =
                self.rev or null;
            }
          ];
        };
    };
}
