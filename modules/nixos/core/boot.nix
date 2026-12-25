{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  # Boot splash: "nixos-chase-glitch" (github:DanielTallon/nix-packages; scripts MIT, logo
  # CC BY 4.0 from NixOS/branding): the NixOS logo with a light running round the six
  # lambdas, and a short glitch burst once per loop. In the author's own colours: the logo's
  # two blues and white "NixOS" on pure black (on an OLED panel, pixels off), neon cyan and
  # pink in the glitch.
  upstreamSplash = pkgs.callPackage "${inputs.nix-packages}/plymouth-nixos-chase/package.nix" {
    settings = {
      # Rendered for the laptop's panel (3072x1920) and drawn there 1:1 (DeviceScale
      # below), so it is as sharp as the vector logo. The frame, with the logo's own clear
      # space, is 37.5% of the panel's height, the proportion the theme was designed at
      # (400 px on 1080p); the logo itself is 468 px tall.
      height = 720;
      # The chase twice per loop (3.8 s), with one burst; the splash starts on the burst.
      glitch = 2;
    };
  };

  # The package's frames with our script (splash.script): it centres on the area every
  # display shows and lays out again when the displays change (the package's script places
  # the logo once, on the firmware framebuffer, and it ended up off centre after i915 took
  # over), with text sized for the panel. The build fills in the same placeholders, from the
  # shell variables the package's own build and install set ($themedir, $frame_count and the
  # colours), plus a frame table: the glitch loop is the chase twice, so identical frames
  # are kept once (30 files for 48 frames, each loaded once at boot). The loop starts on the
  # glitch burst, which logo-glitch.py puts at BURST_AT of the loop (0.62: 2.3 s in), so
  # the splash opens with it.
  splash = upstreamSplash.overrideAttrs (old: {
    installPhase = old.installPhase + ''
      script="$themedir/$(basename "$themedir").script"
      ticks=$(sed -n 's/^ticks_per_frame = \([0-9]*\);$/\1/p' "$script")
      burst_at=$(sed -n 's/^BURST_AT = \([0-9.]*\).*/\1/p' \
        ${inputs.nix-packages}/plymouth-nixos-chase/logo-glitch.py)
      start=$(awk -v n="$frame_count" -v at="$burst_at" 'BEGIN { print int(n * at) }')
      declare -A first=()
      table=
      for i in $(seq 1 "$frame_count"); do
        sum=$(sha256sum < "$themedir/frame-$i.png")
        sum=''${sum%% *}
        if [ -n "''${first[$sum]:-}" ]; then
          rm "$themedir/frame-$i.png"
        else
          first[$sum]=$i
        fi
        table+="frame_file[$((i - 1))] = ''${first[$sum]}; "
      done
      sed -e "s/FRAME_COUNT_PLACEHOLDER/$frame_count/" \
          -e "s/FRAME_TABLE_PLACEHOLDER/$table/" \
          -e "s/TICKS_PER_FRAME_PLACEHOLDER/$ticks/" \
          -e "s/START_FRAME_PLACEHOLDER/$start/" \
          -e "s/BACKGROUND_PLACEHOLDER/$background/" \
          -e "s/TEXT_PLACEHOLDER/$text/" \
          -e "s/LABEL_PLACEHOLDER/$label/" \
          -e "s/ERROR_PLACEHOLDER/$error/" \
          -e "s/MESSAGE_PLACEHOLDER/$message/" \
          ${./splash.script} > "$script"
      if [ -z "$ticks" ] || [ -z "$burst_at" ] || grep -n PLACEHOLDER "$script"; then
        echo "splash.script: a placeholder was not filled in" >&2
        exit 1
      fi
    '';
  });
in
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
      themePackages = [ splash ];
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
