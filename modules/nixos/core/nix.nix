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

    # Generations stay recoverable for a month; the boot menu keeps the newest 20.
    gc = {
      automatic = true;
      dates = "weekly";
      randomizedDelaySec = "45min";
      options = "--delete-older-than 30d";
    };
  };

  # command-not-found replacement + `comma` backed by the weekly prebuilt database.
  programs = {
    nix-index-database.comma.enable = true;
    command-not-found.enable = false;
    # Dynamic loader shim for unmodified upstream binaries (language servers, SDK tools).
    nix-ld.enable = true;
  };

  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

  # nh: friendlier rebuilds with its own build output and package diff, and a cleaner GC
  # front-end. nvd and nom stay for plain `nix build` and for diffing any two closures.
  programs.nh = {
    enable = true;
    flake = "/home/${config.workstation.user.name}/nix-config";
  };
}
