_:

let
  userPrefs = import ./preferences.nix;
in
{
  imports = [
    ../../modules/home/core.nix
    ../../modules/home/shell.nix
    ../../modules/home/git.nix
    ../../modules/home/terminal.nix
    ../../modules/home/fastfetch.nix
    ../../modules/home/applications.nix
    ../../modules/home/development.nix
    ../../modules/home/vscode.nix
  ];

  atelier = {
    terminal.palette = userPrefs.terminal.palette;
    fastfetch.welcome.enable = userPrefs.terminal.welcome;
  };

  home = {
    username = "minhqng";
    homeDirectory = "/home/minhqng";

    stateVersion = "26.11";
  };
}
