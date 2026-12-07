_:

{
  imports = [
    ../../modules/home/core.nix
    ../../modules/home/shell.nix
    ../../modules/home/git.nix
    ../../modules/home/terminal.nix
    ../../modules/home/applications.nix
    ../../modules/home/development.nix
    ../../modules/home/vscode.nix
  ];

  home = {
    username = "minhqng";
    homeDirectory = "/home/minhqng";

    stateVersion = "26.11";
  };
}
