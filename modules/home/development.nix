{ config, pkgs, ... }:

{
  # Programming toolchains and learning environment without heavy cloud/Kubernetes stacks.
  # Binutils is already provided at the system level in modules/nixos/tools.nix.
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

      # Python (project-local venvs with uv / pip; no global numerical stack)
      python315
      uv
      ruff

      # Node.js LTS
      nodejs

      # Android / Kotlin (uses bundled JBR, project Gradle wrapper, and systemd uaccess ADB)
      android-studio
      android-tools

      # Nix language server exposed to GUI editors such as VS Code
      nixd
    ];

    # Keep user-global npm installations writable inside XDG data rather than immutable /nix/store.
    sessionVariables = {
      NPM_CONFIG_PREFIX = "${config.xdg.dataHome}/npm";
    };

    sessionPath = [
      "${config.xdg.dataHome}/npm/bin"
    ];
  };
}
