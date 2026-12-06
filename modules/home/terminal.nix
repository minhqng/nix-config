{ ... }:

{
  programs.ghostty = {
    enable = true;
    enableBashIntegration = true;

    settings = {
      font-family = "JetBrainsMono Nerd Font Mono";
      font-size = 11;

      window-padding-x = 8;
      window-padding-y = 8;

      background-opacity = 1.0;

      cursor-style = "block";
      cursor-style-blink = false;

      shell-integration-features = "no-cursor";

      mouse-hide-while-typing = true;

      confirm-close-surface = true;
    };
  };
}
