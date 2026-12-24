{ lib, pkgs, ... }:

# Colours: every tool takes them from the terminal's own palette (Mineral Jade, terminal.nix),
# so that they follow light and dark by themselves.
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
        grep = "grep --color=auto";
        diff = "diff --color=auto";
        ip = "ip -color=auto";
        ff = "fastfetch";
      };
      initExtra = lib.mkMerge [
        # Every command goes to the history file at once, not when its window closes. Added at the
        # end: Ghostty's and Starship's entries read the exit status of the command, which would
        # otherwise be this one's (and Ghostty would report a failed build as a success).
        (lib.mkBefore ''
          PROMPT_COMMAND+=("history -a")
        '')
        # fastfetch draws its logo with the kitty graphics protocol; elsewhere (console, SSH,
        # tmux) it falls back to the built-in NixOS art (modules/home/shell/fastfetch).
        ''
          fastfetch() {
            local options=()
            [[ $(desktop-mode) == light ]] && options=(--config "$HOME/.config/fastfetch/light.jsonc")
            [[ $TERM == xterm-ghostty || $TERM == xterm-kitty ]] || options+=(--logo-type builtin --logo NixOS)
            command fastfetch "''${options[@]}" "$@"
          }
        ''
      ];
    };

    # Line editing, in bash and everything else that uses readline.
    readline = {
      enable = true; # includes /etc/inputrc
      variables = {
        completion-ignore-case = true;
        completion-map-case = true;
        show-all-if-ambiguous = true;
        colored-completion-prefix = true;
        menu-complete-display-prefix = true;
      };
      bindings = {
        # Tab completes what is certain and shows the rest, then goes through it.
        "\\t" = "menu-complete";
        "\\e[Z" = "menu-complete-backward";
        # Up and down find earlier commands that begin like the one being typed.
        "\\e[A" = "history-search-backward";
        "\\eOA" = "history-search-backward";
        "\\e[B" = "history-search-forward";
        "\\eOB" = "history-search-forward";
        # Ctrl+Backspace and Ctrl+Delete take a word, as in any text field.
        "\\C-h" = "backward-kill-word";
        "\\e[3;5~" = "kill-word";
      };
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

    fzf = {
      enable = true;
      colors = {
        fg = "-1";
        bg = "-1";
        "fg+" = "-1:bold";
        "bg+" = "-1";
        gutter = "-1";
        hl = "2";
        "hl+" = "2:bold";
        prompt = "2";
        pointer = "3";
        marker = "5";
        spinner = "6";
        info = "8";
        header = "8";
        border = "8";
        separator = "8";
        scrollbar = "8";
      };
    };
    zoxide.enable = true;

    tmux = {
      enable = true;
      clock24 = true;
      mouse = true;
      terminal = "tmux-256color";
      historyLimit = 50000;
      focusEvents = true;
      # tmux asks the terminal whether it is light or dark, and has a set of colours for each.
      extraConfig =
        lib.concatMapStrings
          (
            mode:
            let
              c = palette.${mode};
              ansi = lib.elemAt palette.ansi.${mode};
            in
            lib.concatMapAttrsStringSep "" (name: colour: "set -g ${mode}-theme-${name} \"${colour}\"\n") {
              black = c.onAccent;
              red = ansi 1;
              green = ansi 2;
              yellow = ansi 3;
              blue = ansi 4;
              magenta = ansi 5;
              cyan = ansi 6;
              white = c.text;
              light-grey = c.textSecondary;
              dark-grey = c.outline;
            }
          )
          [
            "dark"
            "light"
          ];
    };

    # Short examples for a command: `tldr tar`. It fetches its pages at the first question and
    # again when they are a month old; a timer for that would be one more thing that runs.
    tealdeer = {
      enable = true;
      enableAutoUpdates = false;
      settings.updates.auto_update = true;
    };
  };

  home = {
    packages = with pkgs; [
      # Not `programs.bat`: Home Manager would rebuild bat's cache at every boot, and the
      # greeter would wait for it (0.4 s).
      bat
      hyperfine
      workstation.desktop-mode
    ];

    sessionVariables = {
      MANPAGER = "less -R --use-color -Dd+c -Du+g"; # headings cyan, terms green
      MANROFFOPT = "-P -c";
      SYSTEMD_COLORS = "16";
    };
  };

  xdg.configFile = {
    "bat/config".text = "--theme=ansi\n";
  };
}
