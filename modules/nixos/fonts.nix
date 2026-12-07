{ pkgs, ... }:

{
  fonts = {
    packages = with pkgs; [
      inter
      nerd-fonts.jetbrains-mono

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji

      liberation_ttf
      carlito
      caladea
      stix-two
    ];

    fontconfig = {
      enable = true;

      defaultFonts = {
        sansSerif = [
          "Inter"
          "Noto Sans"
        ];

        serif = [
          "Noto Serif"
        ];

        monospace = [
          "JetBrainsMono Nerd Font Mono"
        ];

        emoji = [
          "Noto Color Emoji"
        ];
      };
    };
  };
}
