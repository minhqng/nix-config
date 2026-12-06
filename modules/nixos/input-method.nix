{ pkgs, ... }:

{
  # Shared Fcitx5 input method stack across desktop profiles, overriding GNOME's
  # default IBus selection. Keep waylandFrontend disabled on GNOME Wayland
  # because Mutter exposes text-input-v3 only (not zwp_input_method_v1/v2),
  # so GTK and Qt clients need IM modules to reach Fcitx5 directly.
  # Future Full NUN milestone: re-evaluate waylandFrontend under Umbriel.
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5.addons = with pkgs; [
      fcitx5-lotus
      qt6Packages.fcitx5-unikey
    ];
  };

  # Fcitx5-Lotus uses fcitx5-lotus-server with an isolated uinput_proxy user
  # and udev ACL on /dev/uinput for non-preedit input modes when a Wayland
  # compositor lacks wlr-virtual-keyboard (such as GNOME Mutter).
  hardware.uinput.enable = true;

  users.users.uinput_proxy = {
    isSystemUser = true;
    group = "input";
  };

  services.udev.packages = [ pkgs.fcitx5-lotus ];
  systemd.packages = [ pkgs.fcitx5-lotus ];
}
