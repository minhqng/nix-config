{ pkgs, ... }:

{
  programs = {
    bash = {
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
      # Standard semantics of ls, cat, grep, find and cd are preserved.
      shellAliases = {
        ll = "ls -alh";
        la = "ls -A";
        ".." = "cd ..";
      };
    };

    starship.enable = true;

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fzf.enable = true;
    zoxide.enable = true;

    eza = {
      enable = true;
      enableBashIntegration = false;
    };

    bat.enable = true;

    tmux = {
      enable = true;
      clock24 = true;
      mouse = true;
    };
  };

  home.packages = with pkgs; [
    dust
    duf
    tealdeer
    lazygit
    glow
    hyperfine
    fastfetch
  ];
}
