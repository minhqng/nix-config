{
  # Per-user configuration. Ownership rule: Home Manager owns files whose content is fully
  # declarative (symlinks into the store). Files an application rewrites at runtime (Dux
  # Shell, qt5ct/qt6ct, Zoom and VS Code settings) are seeded once by `workstation.seed` and
  # then belong to the user. The niri fragments that Dux writes are Dux's alone.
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
