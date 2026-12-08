{
  inputs,
  lib,
  pkgs,
  self,
}:

let
  prod = self.nixosConfigurations.inspiron-7620.config;
  nun = self.nixosConfigurations.inspiron-7620-nun.config;
  gnome = self.nixosConfigurations.inspiron-7620-gnome.config;
  gnomeSpec = prod.specialisation.gnome.configuration;

  lanzabooteEval = self.nixosConfigurations.inspiron-7620.extendModules {
    modules = [
      {
        boot.lanzaboote.enable = lib.mkForce true;
      }
    ];
  };

  assertCheck =
    name: cond: if cond then true else throw "Architecture evaluation check failed: ${name}";

  verifyShared =
    prefix: cfg:
    let
      hm = cfg.home-manager.users.minhqng;
    in
    [
      (assertCheck "${prefix}: hostName" (cfg.networking.hostName == "inspiron-7620"))
      (assertCheck "${prefix}: user uid 1000" (cfg.users.users.minhqng.uid == 1000))
      (assertCheck "${prefix}: user home" (cfg.users.users.minhqng.home == "/home/minhqng"))
      (assertCheck "${prefix}: user not in input group" (
        !builtins.elem "input" cfg.users.users.minhqng.extraGroups
      ))
      (assertCheck "${prefix}: english-only locale" (cfg.i18n.defaultLocale == "en_US.UTF-8"))
      (assertCheck "${prefix}: no extraLocaleSettings" (cfg.i18n.extraLocaleSettings == { }))
      (assertCheck "${prefix}: gnome-keyring enabled" cfg.services.gnome.gnome-keyring.enable)
      (assertCheck "${prefix}: firefox enabled" cfg.programs.firefox.enable)
      (assertCheck "${prefix}: zoom-us enabled" cfg.programs.zoom-us.enable)
      (assertCheck "${prefix}: docker enabled not on boot" (
        cfg.virtualisation.docker.enable && !cfg.virtualisation.docker.enableOnBoot
      ))
      (assertCheck "${prefix}: podman rootless without docker compat" (
        cfg.virtualisation.podman.enable
        && !cfg.virtualisation.podman.dockerCompat
        && !cfg.virtualisation.podman.dockerSocket.enable
      ))
      (assertCheck "${prefix}: libvirtd enabled" cfg.virtualisation.libvirtd.enable)
      (assertCheck "${prefix}: virt-manager enabled" cfg.programs.virt-manager.enable)
      (assertCheck "${prefix}: openssh disabled" (!cfg.services.openssh.enable))
      (assertCheck "${prefix}: firewall enabled" cfg.networking.firewall.enable)
      (assertCheck "${prefix}: kernel tracks linuxPackages_latest" (
        cfg.boot.kernelPackages.kernel.version == pkgs.linuxPackages_latest.kernel.version
      ))
      (assertCheck "${prefix}: lanzaboote inactive by default" (!cfg.boot.lanzaboote.enable))
      (assertCheck "${prefix}: systemd-boot active by default" cfg.boot.loader.systemd-boot.enable)
      (assertCheck "${prefix}: systemd-boot configurationLimit 10" (
        cfg.boot.loader.systemd-boot.configurationLimit == 10
      ))
      (assertCheck "${prefix}: fcitx5-lotus enabled without unikey fallback" (
        builtins.elem pkgs.fcitx5-lotus cfg.i18n.inputMethod.fcitx5.addons
        && !builtins.elem pkgs.qt6Packages.fcitx5-unikey cfg.i18n.inputMethod.fcitx5.addons
      ))
      (assertCheck "${prefix}: agents registry pinned" (
        cfg.nix.registry.agents.flake == inputs.llm-agents
      ))
      (assertCheck "${prefix}: system stateVersion 26.11" (cfg.system.stateVersion == "26.11"))
      (assertCheck "${prefix}: hm stateVersion 26.11" (hm.home.stateVersion == "26.11"))
      (assertCheck "${prefix}: git hm package null" (hm.programs.git.package == null))
      (assertCheck "${prefix}: ghostty HM-owned signature typography & geometry" (
        let
          gs = hm.programs.ghostty.settings;
          expectedThemes = [
            "mineral-jade-dark"
            "mineral-jade-light"
            "glacier-dark"
            "glacier-light"
            "aurum-slate-dark"
            "aurum-slate-light"
          ];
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
      (assertCheck "${prefix}: fastfetch HM-owned layouts, single package & clean starship" (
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
    ];

  verifyNun =
    prefix: cfg:
    let
      hm = cfg.home-manager.users.minhqng;
    in
    verifyShared prefix cfg
    ++ [
      (assertCheck "${prefix}: NUN tag" (cfg.system.nixos.tags == [ "NUN" ]))
      (assertCheck "${prefix}: umbriel enabled" cfg.programs.umbriel.enable)
      (assertCheck "${prefix}: noctalia enabled" cfg.programs.noctalia.enable)
      (assertCheck "${prefix}: noctalia systemd target" (
        cfg.programs.noctalia.systemd.enable
        && cfg.programs.noctalia.systemd.target == "umbriel-session.target"
      ))
      (assertCheck "${prefix}: noctalia systemd ordering avoids target cycle" (
        cfg.systemd.user.services.noctalia.after == [ "umbriel.service" ]
        && !builtins.elem "umbriel-session.target" cfg.systemd.user.services.noctalia.after
        && builtins.elem "graphical-session.target" cfg.systemd.user.services.noctalia.before
        && builtins.elem "umbriel-session.target" cfg.systemd.user.services.noctalia.wantedBy
      ))
      (assertCheck "${prefix}: luciole enabled" cfg.programs.luciole.enable)
      (assertCheck "${prefix}: noctalia-greeter & greetd enabled" (
        cfg.services.displayManager.noctalia-greeter.enable && cfg.services.greetd.enable
      ))
      (assertCheck "${prefix}: fcitx5 waylandFrontend" cfg.i18n.inputMethod.fcitx5.waylandFrontend)
      (assertCheck "${prefix}: no gdm" (!cfg.services.displayManager.gdm.enable))
      (assertCheck "${prefix}: no gnome desktop" (!cfg.services.desktopManager.gnome.enable))
      (assertCheck "${prefix}: no hardware.uinput" (!cfg.hardware.uinput.enable))
      (assertCheck "${prefix}: no uinput_proxy user" (!(cfg.users.users ? uinput_proxy)))
      (assertCheck "${prefix}: no fcitx5-lotus-server unit want" (
        !builtins.elem "fcitx5-lotus-server@minhqng.service" cfg.systemd.targets.multi-user.wants
      ))
      (assertCheck "${prefix}: luciole portal chooser" (
        cfg.xdg.portal.config.umbriel."org.freedesktop.impl.portal.FileChooser" == "luciole;gtk"
      ))
      (assertCheck "${prefix}: hm noctalia enabled without hm systemd" (
        hm.programs.noctalia.enable && !hm.programs.noctalia.systemd.enable
      ))
      (assertCheck "${prefix}: hm noctalia Mineral Jade signature theme" (
        hm.programs.noctalia.settings.theme.source == "custom"
        && hm.programs.noctalia.settings.theme.custom_palette == "MineralJade"
        && hm.programs.noctalia.settings.theme.templates.builtin_ids == [ "luciole" ]
        && hm.programs.noctalia.settings.theme.templates.community_ids == [ ]
        && hm.programs.noctalia.customPalettes ? MineralJade
        && hm.programs.noctalia.customPalettes ? Glacier
        && hm.programs.noctalia.customPalettes ? AurumSlate
      ))
      (assertCheck "${prefix}: hm NUN ghostty translucent blur & scratchpad preserved" (
        hm.programs.ghostty.settings.background-opacity == [ 0.92 ]
        && hm.programs.ghostty.settings.background-blur == [ true ]
        && builtins.any (
          r:
          (r.match.app_id or "") == "^com\\.mitchellh\\.ghostty\\.scratchpad$"
          && (r.default_floating or false)
          && (r.default_scratchpad or "") == "terminal"
        ) hm.programs.umbriel.settings.window_rule
        && builtins.any (
          r:
          (r.match.app_id or "") == "^com\\.mitchellh\\.ghostty$" && (r.default_scrolling_extent or 0) == 0.5
        ) hm.programs.umbriel.settings.window_rule
      ))
      (assertCheck "${prefix}: hm noctalia floating capsule bar without dock" (
        hm.programs.noctalia.settings.bar.default.background_opacity == 0.0
        && hm.programs.noctalia.settings.bar.default.thickness == 34
        && hm.programs.noctalia.settings.bar.default.capsule
        && hm.programs.noctalia.settings.shell.panel.control_center_placement == "floating"
        && hm.programs.noctalia.settings.shell.panel.wallpaper_placement == "floating"
        && hm.programs.noctalia.settings.widget.control-center.glyph == "adjustments-horizontal"
        && !hm.programs.noctalia.settings.location.auto_locate
        && !hm.programs.noctalia.settings.dock.enabled
      ))
      (assertCheck "${prefix}: glib.bin exposes gapplication for DBusActivatable entries" (
        builtins.elem pkgs.glib.bin cfg.environment.systemPackages
      ))
      (assertCheck "${prefix}: hm umbriel & luciole enabled with Mineral Jade defaults" (
        hm.programs.umbriel.enable
        && hm.programs.luciole.enable
        && hm.programs.luciole.settings.browser.color_scheme == "auto"
        && (
          hm.programs.umbriel.settings.output."ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353".mode
          == "3440x1440@99.982"
        )
      ))
      (assertCheck "${prefix}: greeter Mineral Jade signature configuration without passwordless sync" (
        cfg.services.displayManager.noctalia-greeter.passwordlessSyncUsers == [ ]
        && cfg.services.displayManager.noctalia-greeter.settings.user.default == "minhqng"
        && cfg.services.displayManager.noctalia-greeter.settings.session.default == "Umbriel"
        && cfg.services.displayManager.noctalia-greeter.settings.appearance.hide_logo
        && cfg.services.displayManager.noctalia-greeter.settings.appearance.scheme == "Synced"
      ))
      (assertCheck "${prefix}: hm desktop state sync module active and isolated to NUN" (
        builtins.any (p: (p.pname or "") == "nix-config-state") hm.home.packages
        && hm.systemd.user.services ? noctalia-state-restore
        && hm.systemd.user.services ? noctalia-state-debounce
        && hm.systemd.user.services ? noctalia-state-sync
        && hm.systemd.user.services ? noctalia-state-push
        && hm.systemd.user.services ? noctalia-state-reconcile
        && hm.systemd.user.services ? noctalia-state-logout
        && hm.systemd.user.paths ? noctalia-state-watch
        && hm.systemd.user.timers ? noctalia-state-debounce
        && hm.systemd.user.timers ? noctalia-state-push
        && hm.systemd.user.timers ? noctalia-state-reconcile
        && hm.systemd.user.services.noctalia-state-restore.Unit.Before == [ "noctalia.service" ]
        && hm.systemd.user.services.noctalia-state-debounce.Unit.StartLimitIntervalSec == 0
        && !builtins.elem "umbriel-session.target" hm.systemd.user.services.noctalia-state-restore.Unit.After
        && !(hm.xdg.stateFile ? "noctalia/settings.toml")
      ))
      (assertCheck "${prefix}: toplevel drvPath evaluates" (
        builtins.isString cfg.system.build.toplevel.drvPath
      ))
    ];

  verifyGnome =
    prefix: cfg:
    let
      hm = cfg.home-manager.users.minhqng;
    in
    verifyShared prefix cfg
    ++ [
      (assertCheck "${prefix}: GNOME tag" (cfg.system.nixos.tags == [ "GNOME" ]))
      (assertCheck "${prefix}: gdm enabled" cfg.services.displayManager.gdm.enable)
      (assertCheck "${prefix}: gnome desktop enabled" cfg.services.desktopManager.gnome.enable)
      (assertCheck "${prefix}: no umbriel" (!(cfg.programs ? umbriel) || !cfg.programs.umbriel.enable))
      (assertCheck "${prefix}: no noctalia" (!(cfg.programs ? noctalia) || !cfg.programs.noctalia.enable))
      (assertCheck "${prefix}: no luciole" (!(cfg.programs ? luciole) || !cfg.programs.luciole.enable))
      (assertCheck "${prefix}: no noctalia-greeter" (
        !cfg.services.displayManager.noctalia-greeter.enable
      ))
      (assertCheck "${prefix}: no greetd" (!cfg.services.greetd.enable))
      (assertCheck "${prefix}: fcitx5 non-waylandFrontend" (!cfg.i18n.inputMethod.fcitx5.waylandFrontend))
      (assertCheck "${prefix}: hardware.uinput enabled" cfg.hardware.uinput.enable)
      (assertCheck "${prefix}: uinput_proxy user present" (cfg.users.users ? uinput_proxy))
      (assertCheck "${prefix}: fcitx5-lotus-server unit wanted" (
        builtins.elem "fcitx5-lotus-server@minhqng.service" cfg.systemd.targets.multi-user.wants
      ))
      (assertCheck "${prefix}: gnome excludes redundant fallback apps" (
        builtins.elem pkgs.gnome-console cfg.environment.gnome.excludePackages
        && builtins.elem pkgs.gnome-system-monitor cfg.environment.gnome.excludePackages
        && builtins.elem pkgs.papers cfg.environment.gnome.excludePackages
      ))
      (assertCheck "${prefix}: hm gnome ghostty high-opacity no-blur exception" (
        hm.programs.ghostty.settings.background-opacity == [ 0.96 ]
        && hm.programs.ghostty.settings.background-blur == [ false ]
      ))
      (assertCheck "${prefix}: hm desktop/nun modules disabled" (
        !(hm.programs.noctalia.enable or false)
        && !(hm.programs.umbriel.enable or false)
        && !(hm.programs.luciole.enable or false)
        && !(hm.xdg.configFile ? "noctalia/config.toml")
        && !(hm.xdg.configFile ? "umbriel/config.toml")
        && !(hm.systemd.user.services ? noctalia-state-restore)
        && !(hm.systemd.user.paths ? noctalia-state-watch)
        && !(hm.systemd.user.timers ? noctalia-state-reconcile)
        && !(builtins.any (p: (p.pname or "") == "nix-config-state") hm.home.packages)
      ))
      (assertCheck "${prefix}: toplevel drvPath evaluates" (
        builtins.isString cfg.system.build.toplevel.drvPath
      ))
    ];

  lanzabooteChecks = [
    (assertCheck "lanzaboote: enabled on override" lanzabooteEval.config.boot.lanzaboote.enable)
    (assertCheck "lanzaboote: systemd-boot disabled when enabled" (
      !lanzabooteEval.config.boot.loader.systemd-boot.enable
    ))
    (assertCheck "lanzaboote: toplevel drvPath evaluates" (
      builtins.isString lanzabooteEval.config.system.build.toplevel.drvPath
    ))
  ];

  allChecks =
    verifyNun "inspiron-7620" prod
    ++ verifyNun "inspiron-7620-nun" nun
    ++ verifyGnome "inspiron-7620.specialisation.gnome" gnomeSpec
    ++ verifyGnome "inspiron-7620-gnome" gnome
    ++ lanzabooteChecks;

  summary = {
    checksPassed = assertCheck "allChecks" (builtins.all (x: x) allChecks);
    totalAssertions = builtins.length allChecks;
    lanzabooteToplevelDrv = builtins.unsafeDiscardStringContext lanzabooteEval.config.system.build.toplevel.drvPath;
  };
in
pkgs.writeText "evaluation-checks.json" (builtins.toJSON summary)
