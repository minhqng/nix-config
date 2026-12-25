{ callPackage, nix-packages }:

let
  # Boot splash: "nixos-chase-glitch" (github:DanielTallon/nix-packages; scripts MIT, logo
  # CC BY 4.0 from NixOS/branding): the NixOS logo with a light running round the six
  # lambdas, and a short glitch burst once per loop. In the author's own colours: the logo's
  # two blues and white "NixOS" on pure black (on an OLED panel, pixels off), neon cyan and
  # pink in the glitch.
  upstreamSplash = callPackage "${nix-packages}/plymouth-nixos-chase/package.nix" {
    settings = {
      # Rendered for the laptop's panel (3072x1920) and drawn there 1:1 (DeviceScale in
      # modules/nixos/core/boot.nix), so it is as sharp as the vector logo. The frame, with
      # the logo's own clear space, is 37.5% of the panel's height, the proportion the theme
      # was designed at (400 px on 1080p); the logo itself is 468 px tall.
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
        ${nix-packages}/plymouth-nixos-chase/logo-glitch.py)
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
splash
