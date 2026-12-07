{ pkgs, ... }:

{
  hardware.graphics = {
    enable = true;
    # Audited approved software stack has no 32-bit OpenGL/Vulkan requirement (Android Studio bundles its own 32-bit FHS libs).
    enable32Bit = false;

    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  environment.systemPackages = with pkgs; [
    mesa-demos
    vulkan-tools
    libva-utils
    intel-gpu-tools
    drm_info
  ];
}
