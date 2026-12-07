{ pkgs, ... }:

{
  # Shared Fcitx5 input method engine stack.
  # Desktop-specific frontend and Lotus helper ownership live in profiles/desktop-*.nix
  # because Umbriel provides zwp_virtual_keyboard_v1 natively whereas GNOME Mutter requires uinput_proxy.
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5.addons = with pkgs; [
      fcitx5-lotus
      # Temporary fallback until Lotus passes full runtime acceptance across both desktops.
      qt6Packages.fcitx5-unikey
    ];
  };
}
