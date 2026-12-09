{ config, ... }:

{
  hardware = {
    enableRedistributableFirmware = true; # iwlwifi AX211, SOF audio, i915 GuC/HuC/DMC
    cpu.intel.updateMicrocode = config.hardware.enableRedistributableFirmware;

    bluetooth = {
      enable = true;
      # GNOME-like: adapter comes up at boot so paired devices reconnect; Dux toggles it.
      powerOnBoot = true;
      settings.General = {
        # Battery level of headsets etc. over the BlueZ Battery interface (shown by Dux).
        Experimental = true;
        FastConnectable = true;
      };
    };

    # External monitor brightness over DDC/CI (Dux Shell brightness slider, ddcutil).
    i2c.enable = true;
  };

  services = {
    # Dell publishes BIOS/EC/Thunderbolt/dock firmware on LVFS.
    fwupd.enable = true;

    # Thunderbolt 4 device authorization (docks, NVMe enclosures) honouring the BIOS
    # security level; replaces a manual sysfs write per device.
    hardware.bolt.enable = true;

    # Firmware/EC owns thermals on this Dell (int3400 DPTF + dell_pc platform_profile).
    # thermald is intentionally not enabled: power-profiles-daemon already drives
    # platform_profile and EPP, and a second policy daemon would compete with it.
  };
}
