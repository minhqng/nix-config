{ lib, pkgs, ... }:

# Terminal programs that are there for their looks: those that `showcase` (pkgs/showcase) arranges
# on the wallpaper, each as a command of its own, and the moon (docs/desktop.md). One for each
# kind; the system monitor among them is Dux's `dgop top`.
#
# They take the terminal's colours. cava and rmatrix want exact ones, so they get those of the
# desktop's mode (pkgs/desktop-mode.nix).
let
  palette = import ../../theme/mineral-jade.nix;
in
{
  home.packages = with pkgs; [
    asciiquarium-transparent
    cbonsai
    linecast
    pipes-rs
    rmatrix
    # cava is here already: Dux's media panel draws with it.
  ];

  xdg.configFile = lib.genAttrs' [ "dark" "light" ] (
    mode:
    let
      c = palette.${mode};
    in
    lib.nameValuePair "cava/${mode}" {
      text = lib.generators.toINI { } {
        color = {
          gradient = 1;
          gradient_color_1 = "'${c.jadeContainer}'";
          gradient_color_2 = "'${c.jade}'";
          gradient_color_3 = "'${c.onJadeContainer}'";
          gradient_color_4 = "'${c.champagne}'";
        };
      };
    }
  );

  programs.bash = {
    shellAliases = {
      aquarium = "asciiquarium --transparent";
      bonsai = "cbonsai --live --infinite --time 0.03 --wait 8 --life 48 --multiplier 6";
      # The moon needs no network. linecast would ask one web service where it is and, given a
      # place (Hạ Long), two others about that; a proxy that is not there keeps it from both.
      moon = "https_proxy=http://127.0.0.1:9 linecast moon --location 20.95,107.07 --lang vi --24h";
      pipes = "pipes-rs --color-mode ansi --kinds curved --fps 30 --turn-chance 0.12";
    };
    initExtra = ''
      cava() { command cava -p "$HOME/.config/cava/$(desktop-mode)" "$@"; }
      matrix() {
        # It fades to black, so that on a dark window only longer tails are seen.
        local look=(--color '${palette.dark.jade}' --bold --tail-min 16 --tail-max 50)
        [[ $(desktop-mode) == light ]] && look=(--color '${palette.light.jade}')
        rmatrix "''${look[@]}" --density 0.8 --speed 0.7 "$@"
      }
    '';
  };
}
