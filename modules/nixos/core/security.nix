{ config, lib, ... }:

{
  security = {
    sudo = {
      enable = true;
      execWheelOnly = true;
      # Show password feedback; the default silent prompt confuses first-time users.
      extraConfig = ''
        Defaults pwfeedback
        Defaults timestamp_timeout=10
      '';
    };

    polkit.enable = true;
    rtkit.enable = true;
  };

  # Inbound SSH stays off on a personal laptop; outbound SSH is a client concern.
  services.openssh.enable = false;

  networking.firewall.enable = true;

  # Guard invariants that are easy to regress silently.
  assertions = [
    {
      assertion = !config.services.openssh.enable;
      message = "OpenSSH server must remain disabled on this workstation.";
    }
    {
      assertion = !(lib.elem "input" config.users.users.${config.workstation.user.name}.extraGroups);
      message = "The primary user must not receive raw read access to every input device (input group).";
    }
  ];
}
