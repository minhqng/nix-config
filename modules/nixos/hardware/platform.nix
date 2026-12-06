{ pkgs, ... }:

{
  # Hardware firmware and CPU microcode
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  # Bluetooth infrastructure
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  # Firmware management
  services.fwupd.enable = true;

  # Hardware diagnostics
  environment.systemPackages = with pkgs; [
    lm_sensors
    ethtool
    brightnessctl
    alsa-utils
    iw
  ];
}
