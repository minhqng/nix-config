_:

{
  hardware = {
    enableRedistributableFirmware = true; # iwlwifi AX211, SOF audio, i915 GuC/HuC/DMC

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
    # package at 56-58 C (measured 2026-12-15). thermald's adaptive mode (the NixOS module's
    # default) applies Dell's tables from the data vault. They go by the firmware's thermal
    # mode (OEM variable 0, int3400's odvp0), which power-profiles-daemon sets through
    # platform_profile, and by the board sensor at the M.2 slot (NGFF):
    #   Balanced     PL1 53 W, 45 W from 59 C; the processor throttles at 92 C
    #   Performance  63 W, 50 W from 52 C; throttles at 100 C
    #   Power Saver  45 W, 40 W from 50 C; 92 C (the same on battery)
    # On battery, Balanced and Performance get 45 W, and 10 W from 66 C; 92 C.
    thermald.enable = true;
  };

  # On SIGTERM thermald sleeps twice for a second (main.cpp, thd_engine.cpp), and a shutdown with
  # it. A clean exit would also put back the power limits that it found (thd_cdev_rapl_restore.cpp)
  # and the thermal zones' policies; at a shutdown the next boot does that. After `systemctl stop
  # thermald`, or a switch to a system without it, Dell's limits stay until a reboot.
  systemd.services.thermald.serviceConfig = {
    KillSignal = "SIGKILL";
    SuccessExitStatus = "SIGKILL";
  };
}
