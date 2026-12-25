{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  boot = {
    # Newest upstream stable kernel series (kernel.org "stable" moniker), not the LTS default.
    # Rollback path: previous generations keep their kernels in the boot menu.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
      systemd-boot = {
        enable = true;
        # How many generations the menu offers; garbage collection always keeps these (nix.nix).
        # The builder lists the newest ones, whether or not any of them has ever started: with 3,
        # a third attempt at a change would push the last one that works out of the menu. Two
        # more cost next to nothing, because generations on the same inputs share almost all of
        # their files, and at most 57 MiB each on the 2 GiB ESP.
        configurationLimit = 5;
        # Editing the kernel command line at the menu would allow `init=/bin/sh` bypasses.
        editor = false;
        consoleMode = "max";
      };

      efi.canTouchEfiVariables = true;
      # Two seconds to choose an older generation; any key stops the clock. Windows starts from
      # F12 or Dux's power menu ("Reboot to Windows Boot Manager"). systemd-boot prefers the EFI
      # variable LoaderConfigTimeout, which the menu's own timeout keys and `bootctl set-timeout`
      # write, to this value; `bootctl set-timeout ""` removes it (systemd-boot(7), bootctl(1)).
      timeout = 2;
    };

    initrd = {
      # Stage 1 is systemd-based (the only initrd NixOS provides). Early KMS so Plymouth
      # and the greeter start at native resolution without a mode switch.
      kernelModules = [ "i915" ];
    };

    # Graphical boot: the Dell logo (firmware), then the splash until the greeter.
    plymouth = {
      enable = true;
      theme = "nixos-chase-glitch";
      themePackages = [
        (pkgs.callPackage ../../../pkgs/boot-splash { inherit (inputs) nix-packages; })
      ];
      # The theme draws pre-rendered frames at their own size; Plymouth would double them
      # on the HiDPI panel (blurry), so every display is driven at scale 1.
      extraConfig = "DeviceScale=1";
      # "Booting…" and the prompts in the desktop's interface face (the only font in the
      # initrd; the default is DejaVu Sans).
      font = "${pkgs.inter}/share/fonts/truetype/InterVariable.ttf";
    };

    consoleLogLevel = lib.mkDefault 3; # errors only; raise for debugging
    # `splash` comes from boot.plymouth.
    kernelParams = [
      "quiet"
      "udev.log_level=3"
      "systemd.show_status=auto"
    ];

    tmp.cleanOnBoot = true;
  };

  # PID 1 stops handling mounts for the rest of a second once it has seen five of them, and the
  # kernel's own file systems use those up. /boot, /home and /run/wrappers then waited 0.75 s at
  # every boot with their devices ready, and the login screen with them (SYSTEMD_DEFAULT_… in
  # systemd's docs/ENVIRONMENT.md). Stage 1 did the same to the root file system.
  systemd.managerEnvironment.SYSTEMD_DEFAULT_MOUNT_RATE_LIMIT_BURST = "100";
  boot.initrd.systemd.managerEnvironment.SYSTEMD_DEFAULT_MOUNT_RATE_LIMIT_BURST = "100";

  # Dual boot: Windows lives on its own ESP. It is reached through the firmware one-shot
  # menu (F12) or Dux's power menu "Reboot to Windows Boot Manager" (EFI BootNext through
  # pkexec, see desktop/dux.nix; the entry is preset in modules/home/desktop/dux.nix), which
  # needs efibootmgr.
  environment.systemPackages = [ pkgs.efibootmgr ];
}
