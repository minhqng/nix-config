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

    # Intel DPTF: the firmware expects a userspace adaptive policy (the int3400 device offers
    # no passive/active UUIDs, only its data vault). Without one, PL1 stays at the firmware's
    # 20 W in every power profile; an all-core load then settles at about 1.3 GHz with the
    # package at 56-58 C (measured 2026-12-15). Dell's table in the data vault allows PL1
    # from 8 to 53 W (TCPU ppcc), with passive tables per mode (balance, cool, performance,
    # quiet, dc). thermald's adaptive mode (the NixOS module's default) applies those tables;
    # it reads power-profiles-daemon's active profile over D-Bus as an input ("Power_slider",
    # DEVELOPER.md) and leaves platform_profile and EPP to it.
    thermald.enable = true;
  };
}
