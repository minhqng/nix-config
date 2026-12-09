{ pkgs, ... }:

{
  # Intel Iris Xe (Alder Lake-P GT2, i915). Mesa provides GL/Vulkan; VA-API needs the
  # iHD driver, QSV/oneVPL needs vpl-gpu-rt (used by browsers' and ffmpeg's encoders).
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  };
}
