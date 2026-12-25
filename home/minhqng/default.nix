{
  imports = [ ../../modules/home ];

  # Matches the system's first release; never change it (stateful Home Manager defaults).
  home.stateVersion = "26.11";

  programs.git.settings.user = {
    name = "minhqng";
    email = "minhnq.181005@gmail.com";
  };
}
