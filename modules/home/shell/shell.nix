{ lib, pkgs, ... }:

let
  palette = import ../../theme/mineral-jade.nix;
in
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
      # fastfetch draws its logo with the kitty graphics protocol; elsewhere (console, SSH,
      # tmux) it falls back to the built-in NixOS art (modules/home/shell/fastfetch.nix).
      initExtra = ''
        fastfetch() {
          case $TERM in
            xterm-ghostty | xterm-kitty) command fastfetch "$@" ;;
            *) command fastfetch --logo-type builtin --logo NixOS "$@" ;;
          esac
        }
      '';
    };

    # Starship's catppuccin-powerline preset, segment for segment (starship.toml), in
    # Mineral Jade: jade, sage, champagne, celadon, blue and slate capsules with
    # dark text on each, success and error carried by the prompt character.
    starship = {
      enable = true;
      settings = lib.recursiveUpdate (builtins.fromTOML (builtins.readFile ./starship.toml)) {
        palettes.mineral_jade = with palette.dark; {
          inherit
            jade
            sage
            champagne
            celadon
            info
            amethyst
            error
            ;
          slate = textMuted;
          crust = onAccent;
          text = palette.dark.text;
        };
      };
    };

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
  ];
}
