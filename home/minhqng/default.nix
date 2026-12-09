{ osConfig, ... }:

{
  imports = [ ../../modules/home ];

  home = {
    username = osConfig.workstation.user.name;
    homeDirectory = "/home/${osConfig.workstation.user.name}";
    # Matches the system's first release; never change it (stateful Home Manager defaults).
    stateVersion = "26.11";
  };

  programs.git.settings.user = {
    name = "minhqng";
    email = "minhnq.181005@gmail.com";
  };
}
