{ lib, pkgs, ... }:

{
  boot = {
    # Newest upstream stable kernel series (kernel.org "stable" moniker), not the LTS default.
    # Rollback path: previous generations keep their kernels in the boot menu.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      systemd-boot = {
        enable = true;
        # ESP is 2 GiB. A generation costs at most one kernel + initrd (~60 MiB with a
        # new kernel, ~0 when the kernel is shared), so 20 entries stay well below 1.5 GiB.
        configurationLimit = 20;
        # Editing the kernel command line at the menu would allow `init=/bin/sh` bypasses.
        editor = false;
        consoleMode = "max";
      };

      efi.canTouchEfiVariables = true;
      timeout = 3;
    };

    initrd = {
      # Stage 1 is systemd-based (the only initrd NixOS provides). Early KMS so Plymouth
      # and the greeter start at native resolution without a mode switch.
      kernelModules = [ "i915" ];
    };

    # Graphical boot using the firmware (Dell) logo, handed off flicker-free to the greeter.
    plymouth = {
      enable = true;
      theme = "bgrt";
    };

    consoleLogLevel = lib.mkDefault 3; # errors only; raise for debugging
    kernelParams = [
      "quiet"
      "splash"
      "udev.log_level=3"
      "systemd.show_status=auto"
    ];

    tmp.cleanOnBoot = true;
  };

  # Dual boot: Windows lives on its own ESP. It is reached through the firmware one-shot
  # menu (F12) or Dux's power menu "Reboot to <entry>" (EFI BootNext through pkexec; added under
  # Settings → Power & Sleep → Reboot targets), which needs efibootmgr.
  environment.systemPackages = [ pkgs.efibootmgr ];
}
