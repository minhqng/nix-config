{ pkgs, ... }:

# Dux Shell keeps its preferences in ~/.config/dms/settings.json and rewrites that file
# from Settings, so it is seeded once (version-less, which Dux treats as current-format)
# rather than linked read-only. Only workstation-specific deviations from Dux defaults
# are listed; everything else follows upstream defaults.
let
  settings = {
    # Typography shared with GTK/Qt apps (system fontconfig defaults).
    fontFamily = "Inter";
    monoFontFamily = "JetBrains Mono";
    clockFormat = "24h";

    # Idle policy in seconds (values from Dux's allowed list). Plugged in: screen off
    # after 10 min, lock after 15, never suspend. On battery: screen off and lock after
    # 5 min, suspend after 15. Video playback and meetings inhibit idle (ScreenSaver API).
    acMonitorTimeout = 600;
    acLockTimeout = 900;
    acSuspendTimeout = 0;
    batteryMonitorTimeout = 300;
    batteryLockTimeout = 300;
    batterySuspendTimeout = 900;
    lockBeforeSuspend = true;
    loginctlLockIntegration = true;

    # Fingerprint unlock on the lock screen (password always works as well).
    enableFprint = true;
  };
in
{
  workstation.seed.".config/dms/settings.json".source = pkgs.writeText "dms-settings.json" (
    builtins.toJSON settings
  );
}
