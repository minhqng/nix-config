{
  # Per-user configuration. Ownership rule: Home Manager owns files whose content is fully
  # declarative (symlinks into the store). Files an application rewrites at runtime (Dux
  # Shell settings, niri fragments written by Dux, Zoom/VS Code settings) are seeded once
  # by `workstation.seed` and then belong to the user.
  imports = [
    ./seed.nix

    ./desktop/niri.nix
    ./desktop/dux.nix
    ./desktop/wallpaper.nix
    ./desktop/session.nix
    ./desktop/files.nix
    ./desktop/input-method.nix

    ./apps/browsers.nix
    ./apps/terminal.nix
    ./apps/vscode.nix
    ./apps/office.nix
    ./apps/containers.nix

    ./shell/shell.nix
    ./shell/toys.nix
    ./shell/fastfetch
    ./shell/git.nix
    ./shell/development.nix
  ];
}
