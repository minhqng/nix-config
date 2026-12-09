{ pkgs, ... }:

{
  programs.vscode = {
    enable = true;
    # Extensions installed from the Marketplace keep working next to the Nix-provided ones.
    mutableExtensionsDir = true;

    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;

      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        llvm-vs-code-extensions.vscode-clangd
        ms-python.python
        charliermarsh.ruff
        timonwong.shellcheck
        editorconfig.editorconfig
        vadimcn.vscode-lldb
      ];
    };
  };

  # settings.json stays writable (VS Code's Settings UI and Settings Sync rewrite it);
  # this baseline is seeded once.
  workstation.seed.".config/Code/User/settings.json".source = pkgs.writeText "vscode-settings.json" (
    builtins.toJSON {
      "nix.enableLanguageServer" = true;
      "nix.serverPath" = "nixd";
      "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
      "editor.fontFamily" = "'JetBrains Mono', 'Symbols Nerd Font Mono', monospace";
      "editor.fontLigatures" = true;
      "terminal.integrated.fontFamily" = "'JetBrains Mono', 'Symbols Nerd Font Mono'";
      "window.titleBarStyle" = "custom";
      "window.menuBarVisibility" = "toggle";
      "telemetry.telemetryLevel" = "off";
      "update.mode" = "none";
      "extensions.autoUpdate" = false;
    }
  );
}
