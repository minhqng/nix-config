{ pkgs, ... }:

let
  palette = import ../../theme/mineral-jade.nix;

  # Editor look: the Mineral Jade extension, following the desktop's light/dark preference,
  # a thin smooth caret and the shared monospace family. Re-applied on every activation.
  look = {
    "workbench.colorTheme" = "Mineral Jade Dark";
    "workbench.preferredDarkColorTheme" = "Mineral Jade Dark";
    "workbench.preferredLightColorTheme" = "Mineral Jade Light";
    "window.autoDetectColorScheme" = true;
    "editor.fontFamily" = "'${palette.fonts.mono}', monospace";
    "editor.fontSize" = 14;
    "editor.fontLigatures" = true;
    "terminal.integrated.fontFamily" = "'${palette.fonts.mono}'";
    "editor.cursorStyle" = "line";
    "editor.cursorWidth" = 2;
    "editor.cursorBlinking" = "smooth";
    "editor.cursorSmoothCaretAnimation" = "on";
    "editor.smoothScrolling" = true;
    "workbench.list.smoothScrolling" = true;
    "terminal.integrated.smoothScrolling" = true;
    "terminal.integrated.cursorStyle" = "line";
    "terminal.integrated.cursorBlinking" = true;
  };
in
{
  programs.vscode = {
    enable = true;
    # Extensions installed from the Marketplace keep working next to the Nix-provided ones.
    mutableExtensionsDir = true;

    # No userSettings here (nor enableUpdateCheck/enableExtensionUpdateCheck, which become
    # userSettings): any of them would make settings.json a read-only store link.
    profiles.default.extensions = with pkgs.vscode-extensions; [
      jnoortheen.nix-ide
      llvm-vs-code-extensions.vscode-clangd
      ms-python.python
      charliermarsh.ruff
      timonwong.shellcheck
      editorconfig.editorconfig
      vadimcn.vscode-lldb
      (pkgs.callPackage ./vscode-theme.nix { })
    ];
  };

  # Sign-ins go to the GNOME Keyring. VS Code does not recognise this desktop and would
  # otherwise keep them behind a password that everyone knows ("basic").
  workstation.seed.".vscode/argv.json" = rec {
    managed.password-store = "gnome-libsecret";
    source = pkgs.writeText "vscode-argv.json" (
      builtins.toJSON (managed // { enable-crash-reporter = false; })
    );
  };

  # settings.json stays writable (VS Code's Settings UI and Settings Sync rewrite it): the
  # baseline is seeded once, the look is merged on every activation.
  workstation.seed.".config/Code/User/settings.json" = {
    source = pkgs.writeText "vscode-settings.json" (
      builtins.toJSON (
        {
          "nix.enableLanguageServer" = true;
          "nix.serverPath" = "nixd";
          "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
          "window.titleBarStyle" = "custom";
          "window.menuBarVisibility" = "toggle";
          "telemetry.telemetryLevel" = "off";
          "update.mode" = "none";
          "extensions.autoUpdate" = false;
          "extensions.autoCheckUpdates" = false;
        }
        // look
      )
    );
    managed = look;
  };
}
