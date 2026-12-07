{ pkgs, ... }:

{
  programs.vscode = {
    enable = true;
    mutableExtensionsDir = true;

    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;
      # Deep-merge baseline IDE settings into ~/.config/Code/User/settings.json without overwriting user tweaks.
      mutableUserSettings = true;

      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        llvm-vs-code-extensions.vscode-clangd
        ms-python.python
        ms-python.vscode-pylance
        charliermarsh.ruff
        timonwong.shellcheck
        editorconfig.editorconfig
        vadimcn.vscode-lldb
      ];

      userSettings = {
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
      };
    };
  };
}
