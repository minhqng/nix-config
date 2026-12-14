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
    # LVFS delivers the UEFI CA and dbx updates and Dell dock and peripheral firmware. It
    # has no BIOS for this model: fwupd lists the system firmware as updatable but not
    # supported (2026-12), so BIOS updates come from Dell (F12 BIOS flash or the Windows
    # installer).
    fwupd.enable = true;

    # Thunderbolt 4 device authorization (docks, NVMe enclosures) honouring the BIOS
    # security level; replaces a manual sysfs write per device.
    hardware.bolt.enable = true;

    # Firmware/EC owns thermals on this Dell (int3400 DPTF + dell_pc platform_profile), and
    # power-profiles-daemon drives platform_profile and EPP. thermald would not compete with
    # it: its adaptive mode applies Dell's DPTF tables and reads the active profile over
    # D-Bus as an input (DEVELOPER.md, "Power_slider"). It stays off until the
    # thermal-headroom check in docs/validation.md shows that the firmware's sustained
    # limit (20 W in Balanced) holds the CPU back.
  };
}
