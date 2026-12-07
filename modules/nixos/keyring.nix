{ pkgs, ... }:

{
  # Shared Secret Service provider across desktop profiles (NUN and GNOME).
  # greetd's PAM stack includes/substacks login, sharing pam_gnome_keyring unlock behavior with GDM.
  services.gnome.gnome-keyring.enable = true;

  # Shared graphical keyring manager across both desktops.
  programs.seahorse.enable = true;

  # Keep inbound SSH disabled by default on the personal laptop.
  services.openssh.enable = false;

  environment.systemPackages = with pkgs; [
    libsecret
  ];
}
