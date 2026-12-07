{
  config,
  lib,
  pkgs,
  osConfig ? null,
  ...
}:

let
  hostName = if osConfig != null then osConfig.networking.hostName else "inspiron-7620";
  noctaliaPkg = config.programs.noctalia.package;
  luciolePkg = config.programs.luciole.package;

  syncToolSrc = ../../../../tools/desktop-state-sync;

  runtimeBinPath = lib.makeBinPath [
    pkgs.git
    pkgs.openssh
    pkgs.gitleaks
    pkgs.libnotify
    pkgs.systemd
    pkgs.coreutils
    noctaliaPkg
    luciolePkg
  ];

  nixConfigStatePkg = pkgs.stdenvNoCC.mkDerivation {
    pname = "nix-config-state";
    version = "1.0.0";
    src = syncToolSrc;
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.makeWrapper ];

    installPhase = ''
      mkdir -p "$out/lib" "$out/bin"
      cp -r "$src/desktop_state_sync" "$out/lib/"
      makeWrapper "${pkgs.python3}/bin/python3" "$out/bin/nix-config-state" \
        --add-flags "-B -m desktop_state_sync.cli" \
        --set PYTHONPATH "$out/lib" \
        --set-default NIX_CONFIG_STATE_HOST "${hostName}" \
        --set-default NIX_CONFIG_STATE_PROFILE "nun" \
        --set-default NIX_CONFIG_STATE_BRANCH "state/${hostName}" \
        --set-default NIX_CONFIG_STATE_REMOTE_URL "git@github.com:minhqng/nix-config.git" \
        --prefix PATH : "${runtimeBinPath}"
    '';
  };
in
{
  home.packages = [ nixConfigStatePkg ];

  systemd.user = {
    services = {
      noctalia-state-restore = {
        Unit = {
          Description = "Restore synchronized Noctalia and Luciole desktop preferences";
          After = [ "umbriel.service" ];
          Before = [ "noctalia.service" ];
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          Environment = [ "NIX_CONFIG_STATE_SYSTEMD_TIMERS=1" ];
          ExecStart = "${nixConfigStatePkg}/bin/nix-config-state reconcile-login";
        };
        Install.WantedBy = [ "umbriel-session.target" ];
      };

      noctalia-state-debounce = {
        Unit = {
          Description = "Coalesce burst GUI preference writes into quiet-time debounce window";
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
          # Rapid GUI slider/toggle edits can trigger >5 writes in 10s; disable start-rate limit so path watcher stays active.
          StartLimitIntervalSec = 0;
        };
        Service = {
          Type = "oneshot";
          Environment = [ "NIX_CONFIG_STATE_SYSTEMD_TIMERS=1" ];
          ExecStart = "${nixConfigStatePkg}/bin/nix-config-state mark-dirty";
        };
      };

      noctalia-state-sync = {
        Unit = {
          Description = "Sanitize, validate, and commit captured desktop preferences";
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Service = {
          Type = "oneshot";
          Environment = [ "NIX_CONFIG_STATE_SYSTEMD_TIMERS=1" ];
          ExecStart = "${nixConfigStatePkg}/bin/nix-config-state capture";
        };
      };

      noctalia-state-push = {
        Unit = {
          Description = "Fast-forward push desktop state snapshot branch to GitHub";
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Service = {
          Type = "oneshot";
          ExecStart = "${nixConfigStatePkg}/bin/nix-config-state push";
        };
      };

      noctalia-state-reconcile = {
        Unit = {
          Description = "Reconcile missed preference writes and flush pending remote pushes";
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Service = {
          Type = "oneshot";
          Environment = [ "NIX_CONFIG_STATE_SYSTEMD_TIMERS=1" ];
          ExecStart = "${nixConfigStatePkg}/bin/nix-config-state reconcile-periodic";
        };
      };

      noctalia-state-logout = {
        Unit = {
          Description = "Best-effort non-blocking desktop preference flush on session stop";
          After = [
            "noctalia-state-restore.service"
            "noctalia.service"
          ];
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.coreutils}/bin/true";
          ExecStop = "${nixConfigStatePkg}/bin/nix-config-state flush-on-logout";
          TimeoutStopSec = "5s";
        };
        Install.WantedBy = [ "umbriel-session.target" ];
      };
    };

    paths.noctalia-state-watch = {
      Unit = {
        Description = "Watch Noctalia and Luciole mutable desktop preference files";
        DefaultDependencies = false;
        After = [
          "noctalia-state-restore.service"
          "noctalia.service"
        ];
        PartOf = [ "umbriel-session.target" ];
        ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
      };
      Path = {
        PathChanged = [
          "${config.xdg.stateHome}/noctalia/settings.toml"
          "${config.xdg.configHome}/luciole/settings.toml"
          "${config.xdg.configHome}/noctalia/palettes"
        ];
        Unit = "noctalia-state-debounce.service";
      };
      Install.WantedBy = [ "umbriel-session.target" ];
    };

    timers = {
      noctalia-state-debounce = {
        Unit = {
          Description = "25-second quiet-time debounce before capturing desktop preference changes";
          DefaultDependencies = false;
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Timer = {
          OnActiveSec = "25s";
          AccuracySec = "2s";
          Unit = "noctalia-state-sync.service";
        };
      };

      noctalia-state-push = {
        Unit = {
          Description = "Batch remote publication of committed desktop state snapshots";
          DefaultDependencies = false;
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Timer = {
          OnActiveSec = "2min";
          AccuracySec = "15s";
          Unit = "noctalia-state-push.service";
        };
      };

      noctalia-state-reconcile = {
        Unit = {
          Description = "Periodic reconciliation and offline retry for desktop preference sync";
          DefaultDependencies = false;
          After = [
            "noctalia-state-restore.service"
            "noctalia.service"
          ];
          PartOf = [ "umbriel-session.target" ];
          ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
        };
        Timer = {
          OnActiveSec = "3min";
          OnUnitActiveSec = "3min";
          AccuracySec = "15s";
          RandomizedDelaySec = "10s";
          Unit = "noctalia-state-reconcile.service";
        };
        Install.WantedBy = [ "umbriel-session.target" ];
      };
    };
  };
}
