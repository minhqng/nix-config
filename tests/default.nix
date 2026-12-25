{
  self,
  inputs,
  lib,
  pkgs,
}:

# `nix flake check` runs all of these. The VM tests (desktop, interaction, splash) are the
# slowest, up to four minutes each; run one alone with
# `nix build .#checks.x86_64-linux.desktop -L`.
let
  host = self.nixosConfigurations.inspiron-7620;
in
{
  # The complete system closure builds (includes the validated niri config and Home Manager).
  toplevel = host.config.system.build.toplevel;

  lint = import ./lint.nix { inherit pkgs self; };

  # Character-by-character fallback through the real font set and generated configuration.
  fonts = import ./fonts.nix { inherit pkgs lib host; };

  # What needs no session: the font importer, the gestures, the showcase, the shell.
  tools = import ./tools.nix { inherit pkgs self; };

  # WCAG contrast of every text role in the Mineral Jade palette.
  theme = import ./theme.nix { inherit pkgs; };

  # Structural guarantees of the built system (single owners, defaults, PAM policy).
  policy = import ./policy.nix { inherit pkgs lib host; };

  # Boots the greeter and a full niri + Dux session in QEMU.
  desktop = import ./desktop.nix { inherit inputs pkgs; };

  # Window keys, touchpad gestures, capture and small tools in the same session (QEMU).
  interaction = import ./interaction.nix { inherit inputs pkgs; };

  # The boot splash, centred on the panel and after a second display appears (QEMU).
  splash = import ./splash.nix { inherit inputs pkgs; };
}
