{ pkgs, ... }:

{
  hardware = {
    # Firmware and CPU microcode
    enableRedistributableFirmware = true;
    cpu.intel.updateMicrocode = true;

    # Bluetooth infrastructure
    bluetooth = {
      enable = true;
      powerOnBoot = false;
    };
  };

  # Firmware management
  services.fwupd.enable = true;

  # Hardware and peripheral diagnostics
  environment.systemPackages = with pkgs; [
    lm_sensors
    ethtool
    brightnessctl
    alsa-utils
    iw
    v4l-utils
    libinput
  ];
}
