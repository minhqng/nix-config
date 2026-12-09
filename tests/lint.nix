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
    ];
  }
  ''
    cd ${self}
    echo "== nixfmt"
    find . -name '*.nix' -print0 | xargs -0 nixfmt --check
    echo "== statix"
    statix check .
    echo "== deadnix"
    deadnix --fail --exclude hosts/inspiron-7620/hardware-configuration.nix -- .
    echo "== shellcheck"
    find . -name '*.sh' -print0 | xargs -0 shellcheck --shell=bash --external-sources
    echo "== actionlint"
    actionlint .github/workflows/*.yml
    touch $out
  ''
