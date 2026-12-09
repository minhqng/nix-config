_:

{
  programs.ghostty = {
    enable = true;
    settings = {
      font-family = "JetBrains Mono";
      font-size = 11;
      # Colours follow Dux Shell's Material You palette (matugen writes this file). The
      # leading "?" makes the include optional until Dux has generated it once.
      config-file = "?themes/dankcolors";
      window-decoration = "server";
      window-padding-x = 10;
      window-padding-y = 10;
      gtk-single-instance = true;
      shell-integration-features = "cursor,sudo,title";
      mouse-hide-while-typing = true;
      confirm-close-surface = false;
      copy-on-select = false;
      scrollback-limit = 100000000; # bytes
      app-notifications = "no-clipboard-copy";
    };
  };
}
