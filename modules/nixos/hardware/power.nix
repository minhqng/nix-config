_:

{
  powerManagement.enable = true;

  services = {
    # Single power-policy daemon: drives the Dell ACPI platform_profile (cool/quiet/
    # balanced/performance) and Intel EPP; Dux Shell exposes it in its battery panel.
    power-profiles-daemon.enable = true;

    # Battery state, history and charge limits for Dux Shell.
    upower = {
      enable = true;
      criticalPowerAction = "PowerOff";
    };

    logind.settings.Login = {
      # Docked (external display connected) keeps running with the lid closed; niri then
      # turns the internal panel off by itself.
      HandleLidSwitch = "suspend";
      HandleLidSwitchExternalPower = "suspend";
      HandleLidSwitchDocked = "ignore";
      HandlePowerKey = "suspend";
      HandlePowerKeyLongPress = "poweroff";
    };
  };
}
