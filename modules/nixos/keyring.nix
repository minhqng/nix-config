{ pkgs, ... }:

{
  # Shared Secret Service provider across desktop profiles (GNOME and future NUN).
  # Enables D-Bus Secret Service, PAM login keyring integration (picked up by GDM),
  # the ipc_lock capability wrapper, and defaults gcr-ssh-agent to enabled.
  # Future NUN milestone: verify keyring unlocking through greetd/Noctalia Greeter.
  services.gnome.gnome-keyring.enable = true;

  # Shared graphical keyring manager across desktop environments.
  programs.seahorse.enable = true;

  # Provide secret-tool CLI for Secret Service operations and verification.
  environment.systemPackages = with pkgs; [
    libsecret
  ];
}
