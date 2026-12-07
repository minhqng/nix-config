{ pkgs, ... }:

let
  onlyofficeWithFonts = pkgs.onlyoffice-desktopeditors.override {
    extraFontPackages = with pkgs; [
      carlito
      caladea
      inter
      liberation_ttf
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      stix-two
    ];
  };
in
{
  # Shared graphical user applications across NUN and GNOME.
  # Firefox, Zoom, Virt-Manager, Seahorse, and GNOME Disks/utilities live in NixOS modules
  # where system integration (native messaging hosts, portal wrappers, setuid/polkit) applies.
  home.packages = with pkgs; [
    brave-origin
    mpv
    onlyofficeWithFonts
    pdfcraft
    mission-center
    podman-desktop
  ];
}
