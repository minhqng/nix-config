{ config, inputs, ... }:

# Home Manager as a NixOS module: one rebuild activates system and user configuration
# together and both roll back together.
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # A pre-existing unmanaged file is renamed instead of failing activation.
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit inputs; };
    users.${config.workstation.user.name} = ../../../home/${config.workstation.user.name};
  };
}
