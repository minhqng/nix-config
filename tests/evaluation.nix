{
  inputs,
  lib,
  pkgs,
  self,
}:

let
  cfg = self.nixosConfigurations.inspiron-7620.config;
  hm = cfg.home-manager.users.minhqng;

  lanzabooteEval = self.nixosConfigurations.inspiron-7620.extendModules {
    modules = [
      {
        boot.lanzaboote.enable = lib.mkForce true;
      }
    ];
  };

  assertCheck =
    name: cond: if cond then true else throw "Architecture evaluation check failed: ${name}";

  expectedThemes = [
    "mineral-jade-dark"
    "mineral-jade-light"
    "glacier-dark"
    "glacier-light"
    "aurum-slate-dark"
    "aurum-slate-light"
  ];

  allChecks = [
    # Host identity & baseline security
    (assertCheck "hostName" (cfg.networking.hostName == "inspiron-7620"))
    (assertCheck "user uid 1000" (cfg.users.users.minhqng.uid == 1000))
    (assertCheck "user home" (cfg.users.users.minhqng.home == "/home/minhqng"))
    (assertCheck "user not in input group" (!builtins.elem "input" cfg.users.users.minhqng.extraGroups))
    (assertCheck "english-only locale" (cfg.i18n.defaultLocale == "en_US.UTF-8"))
    (assertCheck "no extraLocaleSettings" (cfg.i18n.extraLocaleSettings == { }))
    (assertCheck "openssh disabled" (!cfg.services.openssh.enable))
    (assertCheck "firewall enabled" cfg.networking.firewall.enable)

    # Shared infrastructure & services
    (assertCheck "gnome-keyring enabled" cfg.services.gnome.gnome-keyring.enable)
    (assertCheck "firefox enabled" cfg.programs.firefox.enable)
    (assertCheck "zoom-us enabled" cfg.programs.zoom-us.enable)
    (assertCheck "docker enabled not on boot" (
      cfg.virtualisation.docker.enable && !cfg.virtualisation.docker.enableOnBoot
    ))
    (assertCheck "podman rootless without docker compat" (
      cfg.virtualisation.podman.enable
      && !cfg.virtualisation.podman.dockerCompat
      && !cfg.virtualisation.podman.dockerSocket.enable
    ))
    (assertCheck "libvirtd enabled" cfg.virtualisation.libvirtd.enable)
    (assertCheck "virt-manager enabled" cfg.programs.virt-manager.enable)
    (assertCheck "kernel tracks linuxPackages_latest" (
      cfg.boot.kernelPackages.kernel.version == pkgs.linuxPackages_latest.kernel.version
    ))
    (assertCheck "lanzaboote inactive by default" (!cfg.boot.lanzaboote.enable))
    (assertCheck "systemd-boot active by default" cfg.boot.loader.systemd-boot.enable)
    (assertCheck "systemd-boot configurationLimit 10" (
      cfg.boot.loader.systemd-boot.configurationLimit == 10
    ))
    (assertCheck "agents registry pinned" (cfg.nix.registry.agents.flake == inputs.llm-agents))
    (assertCheck "noctalia cachix substituter removed" (
      !builtins.elem "https://noctalia.cachix.org" cfg.nix.settings.extra-substituters
    ))
    (assertCheck "system stateVersion 26.11" (cfg.system.stateVersion == "26.11"))
    (assertCheck "hm stateVersion 26.11" (hm.home.stateVersion == "26.11"))
    (assertCheck "git hm package null" (hm.programs.git.package == null))

    # Full GNOME consolidation & Fcitx5 Lotus uinput workaround
    (assertCheck "no specialisation remains" (cfg.specialisation == { }))
    (assertCheck "gdm enabled" cfg.services.displayManager.gdm.enable)
    (assertCheck "gnome desktop enabled" cfg.services.desktopManager.gnome.enable)
    (assertCheck "unused gnome background services disabled" (
      !cfg.services.gnome.gnome-browser-connector.enable
      && !cfg.services.gnome.gnome-remote-desktop.enable
      && !cfg.services.gnome.gnome-user-share.enable
      && !cfg.services.gnome.rygel.enable
    ))
    (assertCheck "gnome excludes redundant fallback apps" (
      builtins.elem pkgs.gnome-console cfg.environment.gnome.excludePackages
      && builtins.elem pkgs.gnome-system-monitor cfg.environment.gnome.excludePackages
      && builtins.elem pkgs.papers cfg.environment.gnome.excludePackages
    ))
    (assertCheck "fcitx5-lotus enabled without unikey fallback" (
      builtins.elem pkgs.fcitx5-lotus cfg.i18n.inputMethod.fcitx5.addons
      && !builtins.elem pkgs.qt6Packages.fcitx5-unikey cfg.i18n.inputMethod.fcitx5.addons
    ))
    (assertCheck "fcitx5 non-waylandFrontend" (!cfg.i18n.inputMethod.fcitx5.waylandFrontend))
    (assertCheck "hardware.uinput enabled" cfg.hardware.uinput.enable)
    (assertCheck "uinput_proxy user present" (cfg.users.users ? uinput_proxy))
    (assertCheck "fcitx5-lotus-server unit wanted" (
      builtins.elem "fcitx5-lotus-server@minhqng.service" cfg.systemd.targets.multi-user.wants
    ))

    # Complete NUN ecosystem removal
    (assertCheck "no umbriel/noctalia/luciole enabled" (
      !(cfg.programs.umbriel.enable or false)
      && !(cfg.programs.noctalia.enable or false)
      && !(cfg.programs.luciole.enable or false)
    ))
    (assertCheck "no noctalia-greeter enabled" (
      !(cfg.services.displayManager.noctalia-greeter.enable or false)
    ))
    (assertCheck "no greetd enabled" (!cfg.services.greetd.enable))
    (assertCheck "no umbriel portal config or NUN portals" (
      !(cfg.xdg.portal.config ? umbriel)
      && !builtins.any (
        p: builtins.match ".*(noctalia|umbriel|luciole).*" (p.pname or p.name or "") != null
      ) cfg.xdg.portal.extraPortals
    ))
    (assertCheck "no NUN Home Manager configs, state-sync units, or packages" (
      !(hm.xdg.configFile ? "noctalia/config.toml")
      && !(hm.xdg.configFile ? "umbriel/config.toml")
      && !(hm.xdg.configFile ? "luciole/config.toml")
      && !(hm.systemd.user.services ? noctalia-state-restore)
      && !(hm.systemd.user.paths ? noctalia-state-watch)
      && !(hm.systemd.user.timers ? noctalia-state-reconcile)
      && !(builtins.any (p: (p.pname or "") == "nix-config-state") hm.home.packages)
    ))

    # Atelier Ghostty & Fastfetch invariants
    (assertCheck "ghostty HM-owned signature typography, GNOME opacity & themes" (
      let
        gs = hm.programs.ghostty.settings;
      in
      hm.programs.ghostty.enable
      && hm.programs.ghostty.enableBashIntegration
      && hm.atelier.terminal.palette == "mineral-jade"
      && gs.theme == [ "light:mineral-jade-light,dark:mineral-jade-dark" ]
      && !(hm.xdg.configFile ? "ghostty/themes/noctalia")
      && hm.xdg.configFile ? "ghostty/config"
      && gs.font-family == [ "JetBrainsMono Nerd Font Mono" ]
      && gs.font-size == [ 11 ]
      && gs.window-title-font-family == [ "Inter" ]
      && gs.window-padding-x == [ 14 ]
      && gs.window-padding-y == [ 10 ]
      && gs.window-padding-balance == [ true ]
      && gs.background-opacity == [ 0.96 ]
      && gs.background-blur == [ false ]
      && gs.background-opacity-cells == [ false ]
      && gs.unfocused-split-opacity == [ 0.94 ]
      && gs.minimum-contrast == [ 1.1 ]
      && gs.cursor-style == [ "block" ]
      && gs.cursor-style-blink == [ false ]
      && gs.scrollback-limit-bytes == [ 33554432 ]
      && gs.mouse-hide-while-typing == [ true ]
      && gs.confirm-close-surface == [ true ]
      && gs.shell-integration == [ "detect" ]
      && gs.shell-integration-features == [ "no-cursor" ]
      && builtins.elem "ctrl+alt+h=goto_split:left" gs.keybind
      && builtins.elem "ctrl+alt+l=goto_split:right" gs.keybind
      && builtins.all (
        slug:
        hm.programs.ghostty.themes ? ${slug}
        && builtins.length hm.programs.ghostty.themes.${slug}.palette == 16
        && hm.xdg.configFile ? "ghostty/themes/${slug}"
      ) expectedThemes
    ))
    (assertCheck "fastfetch HM-owned layouts, single package & clean starship" (
      hm.programs.fastfetch.enable
      && hm.programs.starship.enable
      && !hm.atelier.fastfetch.welcome.enable
      && (builtins.length (builtins.filter (p: (p.pname or "") == "fastfetch") hm.home.packages)) == 1
      && builtins.any (p: (p.pname or p.name or "") == "ff") hm.home.packages
      && builtins.any (p: (p.pname or p.name or "") == "fffull") hm.home.packages
      && hm.xdg.configFile ? "fastfetch/config.jsonc"
      && hm.xdg.configFile ? "fastfetch/profiles/compact.jsonc"
      && hm.xdg.configFile ? "fastfetch/profiles/narrow.jsonc"
      && hm.xdg.configFile ? "fastfetch/profiles/plain.jsonc"
      && hm.xdg.configFile ? "fastfetch/profiles/full.jsonc"
      && hm.xdg.configFile ? "fastfetch/logos/mineral-flake.txt"
      && hm.xdg.configFile ? "fastfetch/logos/mineral-flake-compact.txt"
    ))

    # Build & Lanzaboote readiness
    (assertCheck "toplevel drvPath evaluates" (builtins.isString cfg.system.build.toplevel.drvPath))
    (assertCheck "lanzaboote enabled on override" lanzabooteEval.config.boot.lanzaboote.enable)
    (assertCheck "lanzaboote systemd-boot disabled when enabled" (
      !lanzabooteEval.config.boot.loader.systemd-boot.enable
    ))
    (assertCheck "lanzaboote toplevel drvPath evaluates" (
      builtins.isString lanzabooteEval.config.system.build.toplevel.drvPath
    ))
  ];

  summary = {
    checksPassed = assertCheck "allChecks" (builtins.all (x: x) allChecks);
    totalAssertions = builtins.length allChecks;
    lanzabooteToplevelDrv = builtins.unsafeDiscardStringContext lanzabooteEval.config.system.build.toplevel.drvPath;
  };
in
pkgs.writeText "evaluation-checks.json" (builtins.toJSON summary)
