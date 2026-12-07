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

      # Preserve standard semantics of ls, cat, grep, find, and cd.
      shellAliases = {
        ll = "ls -alh";
        la = "ls -A";
        ".." = "cd ..";
      };
    };

    # Use the exact official Catppuccin Powerline preset checked in via modules/home/starship.toml.
    starship = {
      enable = true;
      enableBashIntegration = true;
    };

    direnv = {
      enable = true;
      enableBashIntegration = true;

      nix-direnv.enable = true;
    };

    fzf = {
      enable = true;
      enableBashIntegration = true;
    };

    zoxide = {
      enable = true;
      enableBashIntegration = true;
    };

    # Keep eza available alongside standard ls rather than replacing ls aliases via Bash integration.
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

  xdg.configFile."starship.toml".source = ./starship.toml;

  home.packages = with pkgs; [
    dust
    duf
    tealdeer
    fastfetch
    lazygit
    glow
    hyperfine
  ];
}
