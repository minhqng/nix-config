{ pkgs, ... }:

{
  # Secret Service provider unlocked automatically on login via GDM PAM integration.
  services.gnome.gnome-keyring.enable = true;

  # Graphical keyring manager.
  programs.seahorse.enable = true;

  # Keep inbound SSH disabled by default on the personal laptop.
  services.openssh.enable = false;

  environment.systemPackages = with pkgs; [
    libsecret
  ];
}
