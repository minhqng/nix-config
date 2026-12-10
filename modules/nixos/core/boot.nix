{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  palette = import ../../theme/mineral-jade.nix;
  inherit (palette) dark light;

  # Boot splash: "nixos-chase" (github:DanielTallon/nix-packages; scripts MIT, logo
  # CC BY 4.0 from NixOS/branding): the NixOS logo with a light running round the six
  # lambdas. Recoloured through its base16 interface: background base00, the lambdas
  # base0D and base0C (jade and celadon; it deepens the darker one for separation),
  # "NixOS" and the password prompt base05, "Booting…" base04, errors base08, other
  # messages base0A.
  splash = pkgs.callPackage "${inputs.nix-packages}/plymouth-nixos-chase/package.nix" {
    settings = {
      # Drawn 1:1 (DeviceScale below): a third of the 1440 px external display, a quarter
      # of the 1920 px panel.
      height = 480;
      scheme = {
        base00 = dark.background;
        base01 = dark.backgroundAlt;
        base02 = dark.elevated;
        base03 = dark.textMuted;
        base04 = dark.textSecondary;
        base05 = dark.text;
        base06 = light.backgroundAlt;
        base07 = light.lowest;
        base08 = dark.error;
        base09 = dark.champagne;
        base0A = dark.champagne;
        base0B = dark.jade;
        base0C = dark.celadon;
        base0D = dark.jade;
        base0E = dark.amethyst;
        base0F = dark.sage;
      };
    };
  };
in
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

    # Graphical boot: the Dell logo (firmware), then the splash until the greeter.
    plymouth = {
      enable = true;
      theme = "nixos-chase";
      themePackages = [ splash ];
      # The theme draws pre-rendered frames at their own size; Plymouth would double them
      # on the HiDPI panel (blurry), so every display is driven at scale 1.
      extraConfig = "DeviceScale=1";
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
