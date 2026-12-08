{ pkgs, ... }:

{
  # Fcitx5 Lotus input method stack for GNOME Wayland.
  # GNOME Mutter exposes text-input-v3 only (lacking zwp_virtual_keyboard_v1), so Lotus
  # requires fcitx5-lotus-server@minhqng.service running under the dedicated uinput_proxy user.
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      waylandFrontend = false;
      addons = with pkgs; [
        fcitx5-lotus
      ];
    };
  };

  hardware.uinput.enable = true;

  users.users.uinput_proxy = {
    isSystemUser = true;
    group = "input";
  };

  services.udev.packages = [ pkgs.fcitx5-lotus ];

  systemd = {
    packages = [ pkgs.fcitx5-lotus ];
    targets.multi-user.wants = [ "fcitx5-lotus-server@minhqng.service" ];
  };
}
