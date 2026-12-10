{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  palette = import ../../theme/mineral-jade.nix;
  inherit (palette) dark light;

  # Boot splash: "nixos-chase-glitch" (github:DanielTallon/nix-packages; scripts MIT, logo
  # CC BY 4.0 from NixOS/branding): the NixOS logo with a light running round the six
  # lambdas, and a short glitch burst once per loop. Recoloured through its base16
  # interface: background base00, the lambdas base0D and base0C (jade and celadon; it
  # deepens the darker one for separation), "NixOS" and the password prompt base05,
  # "Booting…" base04, errors base08, other messages base0A, glitch blocks base08 and
  # base0C.
  upstreamSplash = pkgs.callPackage "${inputs.nix-packages}/plymouth-nixos-chase/package.nix" {
    settings = {
      # Rendered for the laptop's panel (3072x1920) and drawn there 1:1 (DeviceScale
      # below), so it is as sharp as the vector logo. The frame, with the logo's own clear
      # space, is 37.5% of the panel's height, the proportion the theme was designed at
      # (400 px on 1080p); the logo itself is 468 px tall.
      height = 720;
      # The chase twice per loop (3.8 s), with one burst near its end.
      glitch = 2;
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

  # The package's frames with our script (splash.script): it centres on the area every
  # display shows and lays out again when the displays change (the package's script places
  # the logo once, on the firmware framebuffer, and it ended up off centre after i915 took
  # over), with text sized for the panel. The build fills in the same placeholders, from the
  # shell variables the package's own build and install set ($themedir, $frame_count and the
  # colours), plus a frame table: the glitch loop is the chase twice, so identical frames
  # are kept once (30 files for 48 frames, each loaded once at boot).
  splash = upstreamSplash.overrideAttrs (old: {
    installPhase = old.installPhase + ''
      script="$themedir/$(basename "$themedir").script"
      ticks=$(sed -n 's/^ticks_per_frame = \([0-9]*\);$/\1/p' "$script")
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
          -e "s/BACKGROUND_PLACEHOLDER/$background/" \
          -e "s/TEXT_PLACEHOLDER/$text/" \
          -e "s/LABEL_PLACEHOLDER/$label/" \
          -e "s/ERROR_PLACEHOLDER/$error/" \
          -e "s/MESSAGE_PLACEHOLDER/$message/" \
          ${./splash.script} > "$script"
      if [ -z "$ticks" ] || grep -n PLACEHOLDER "$script"; then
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
