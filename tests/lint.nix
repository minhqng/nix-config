{ pkgs, self }:

pkgs.runCommand "lint"
  {
    nativeBuildInputs = with pkgs; [
      nixfmt
      statix
      deadnix
      shellcheck
      actionlint
      findutils
      python3
    ];
  }
  ''
    cd ${self}
    echo "== nixfmt"
    find . -name '*.nix' -print0 | xargs -0 nixfmt --check
    echo "== statix"
    statix check .
    echo "== deadnix"
    deadnix --fail --exclude hosts/inspiron-7620/hardware-configuration.nix \
      pkgs/dux/dux-*.nix modules/nixos/desktop/dux-backport/*.nix -- .
    echo "== shellcheck"
    find . -name '*.sh' -print0 | xargs -0 shellcheck --shell=bash --external-sources
    echo "== actionlint"
    actionlint .github/workflows/*.yml
    echo "== keymap (niri.kdl against the docs' key tables)"
    python3 tests/keymap-check.py modules/home/desktop/niri.kdl docs/*.md
    touch $out
  ''
