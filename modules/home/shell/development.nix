{ pkgs, ... }:

# Baseline toolchains for VS Code and the terminal. Project-specific toolchains belong in
# per-project flakes/devShells (direnv + nix-direnv loads them automatically).
{
  home = {
    packages = with pkgs; [
      # C/C++
      gcc
      gdb
      gnumake
      cmake
      ninja
      pkg-config
      clang-tools
      valgrind

      # Python
      python3
      uv
      ruff

      # JavaScript
      nodejs

      # Nix
      nixd
      nixfmt
      nix-output-monitor

      # Android device tooling (adb, fastboot)
      android-tools

      # AI-assisted development and Nix option lookup (MCP server, see .mcp.json)
      claude-code
      mcp-nixos
    ];

    # Global npm installs go to the home directory, not the read-only store.
    sessionVariables.NPM_CONFIG_PREFIX = "$HOME/.local/share/npm";
    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.local/share/npm/bin"
    ];
  };
}
