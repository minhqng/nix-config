{ ... }:

{
  programs.bash = {
    enable = true;

    historySize = 10000;
    historyFileSize = 20000;

    historyControl = [
      "ignoredups"
      "ignorespace"
    ];

    shellOptions = [
      "histappend"
      "checkwinsize"
    ];

    shellAliases = {
      ll = "ls -alh";
      la = "ls -A";
      ".." = "cd ..";
    };
  };

  programs.starship = {
    enable = true;
    enableBashIntegration = true;

    settings = {
      add_newline = true;

      directory = {
        truncation_length = 4;
        truncate_to_repo = true;
      };

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
    };
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true;

    nix-direnv.enable = true;
  };
}
