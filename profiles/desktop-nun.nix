{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  luciolePkg = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  imports = [
    inputs.umbriel.nixosModules.default
    inputs.noctalia.nixosModules.default
    inputs.luciole.nixosModules.default
  ];

  system.nixos.tags = [ "NUN" ];

  programs = {
    umbriel.enable = true;

    noctalia = {
      enable = true;
      systemd = {
        enable = true;
        target = "umbriel-session.target";
      };
      recommendedServices.enable = true;
    };

    luciole = {
      enable = true;
      package = luciolePkg;
    };

    # Shared GNOME Disks backend/GUI exposed to NUN without pulling GNOME Shell.
    gnome-disks.enable = true;
  };

  services = {
    # Required by Luciole for Trash, removable drives, and remote GVfs mounts.
    gvfs.enable = true;
    udisks2.enable = true;

    displayManager = {
      defaultSession = "umbriel";

      noctalia-greeter = {
        enable = true;
        settings.keyboard.layout = "us";
      };
    };
  };

  # Umbriel upstream portal config already sets default=umbriel;gtk and FileChooser=luciole;gtk.
  # Adding Luciole to extraPortals exposes luciole.portal alongside xdg-desktop-portal-umbriel and -gtk.
  xdg.portal = {
    extraPortals = [ luciolePkg ];
    config.umbriel = {
      default = [
        "umbriel"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
      "org.freedesktop.impl.portal.OpenURI" = [ "gtk" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
      "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
    };
  };

  # Umbriel provides zwp_text_input_v3, zwp_input_method_v2, and zwp_virtual_keyboard_v1 natively,
  # so Fcitx5 Lotus operates without fcitx5-lotus-server or /dev/uinput access.
  i18n.inputMethod.fcitx5.waylandFrontend = true;

  # Shared desktop utilities installed automatically under GNOME; expose them in NUN without duplicating GNOME ownership.
  environment.systemPackages = with pkgs; [
    baobab
    gnome-calculator
    gnome-characters
    gnome-clocks
    gnome-font-viewer
    gnome-logs
    gnome-text-editor
    gnome-weather
    loupe
    simple-scan
    snapshot
  ];

  # Upstream noctalia's NixOS module sets `after = [ cfg.systemd.target ]` (`umbriel-session.target`),
  # whereas upstream `umbriel-session.target` (`Wants=graphical-session.target` without
  # `DefaultDependencies=no`) receives an implicit `After=graphical-session.target` from systemd.
  # Paired with noctalia's `Before=graphical-session.target`, that creates an ordering cycle that
  # causes systemd to delete `noctalia.service/start`. Order after `umbriel.service` (matching
  # upstream `assets/noctalia.service.in`) so Noctalia starts once Umbriel exports its Wayland/IPC
  # environment and finishes before `graphical-session.target`.
  systemd.user.services.noctalia.after = lib.mkForce [ "umbriel.service" ];

  home-manager.users.minhqng.imports = [
    ../modules/home/desktop/nun.nix
  ];
}
