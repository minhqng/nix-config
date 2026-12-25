{ config, inputs, ... }:

{
  imports = [ inputs.nix-index-database.nixosModules.nix-index ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      # Members of wheel already hold root through sudo; trusting them lets `nix build`
      # use the daemon's substituters and signatures without re-running as root.
      trusted-users = [
        "root"
        "@wheel"
      ];
      # Keep build logs and derivations needed for debugging and offline rebuilds.
      keep-outputs = true;
      keep-derivations = true;
      # Fail fast instead of hanging on an unreachable substituter.
      connect-timeout = 10;
      download-buffer-size = 268435456;
      # Nix's per-user links under ~/.local/state/nix instead of ~/.nix-profile and
      # ~/.nix-defexpr (channel links, unused on this flake-only system). NixOS already puts
      # both profile locations on PATH; packages come from /etc/profiles/per-user.
      use-xdg-base-directories = true;
    };

    # Flake-only system: no channels. nixosSystem pins the `nixpkgs` registry entry and
    # NIX_PATH to the locked input automatically (nixpkgs.flake.setFlakeRegistry/setNixPath).
    channel.enable = false;
  };

  # command-not-found replacement + `comma` backed by the weekly prebuilt database.
  programs = {
    nix-index-database.comma.enable = true;
    command-not-found.enable = false;
    # Dynamic loader shim for unmodified upstream binaries (language servers, SDK tools).
    nix-ld.enable = true;
  };

  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

  # nh: friendlier rebuilds with its own build output and package diff, and the garbage
  # collection. nvd and nom stay for plain `nix build` and for diffing any two closures.
  programs.nh = {
    enable = true;
    flake = "/home/${config.workstation.user.name}/nix-config";

    # Once a week. What the boot menu lists (boot.nix) stays, so that it never offers a
    # generation whose files are gone; nix.gc goes by age alone and would leave such entries
    # behind. Everything from the last two weeks stays as well: after many rebuilds in one week,
    # the last system on the previous inputs (kernel, Mesa) is no longer among the newest. So do
    # the development shells of projects (direnv).
    clean = {
      enable = true;
      extraArgs = "--keep ${toString config.boot.loader.systemd-boot.configurationLimit} --keep-since 14d --no-direnv";
    };
  };

  # After a missed week the timer catches up at the next boot: not while the session starts.
  systemd.timers.nh-clean.timerConfig.RandomizedDelaySec = "45min";
}
