{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  coreutils,
  gpu-screen-recorder,
  util-linux,
  xdg-user-dirs,
}:

# `dms` and `systemctl` are deliberately taken from the session PATH, as in display-mode:
# their IPC must match the running shell and user manager. Only the plain package is used;
# portal capture needs neither the programs.gpu-screen-recorder module nor its
# cap_sys_admin helper (gsr-kms-server), which serve direct KMS capture.
let
  script = writeShellApplication {
    name = "screen-record";
    runtimeInputs = [
      coreutils
      gpu-screen-recorder
      util-linux # flock
      xdg-user-dirs
    ];
    text = builtins.readFile ./screen-record.sh;
  };

  entry =
    command: name: comment:
    makeDesktopItem {
      name = "screen-record-${command}";
      desktopName = name;
      genericName = "Screen recorder";
      inherit comment;
      exec = "screen-record ${command}";
      icon = "media-record";
      categories = [
        "AudioVideo"
        "Recorder"
      ];
      keywords = [
        "record"
        "recording"
        "screencast"
        "video"
        "capture"
      ];
    };
in
symlinkJoin {
  name = "screen-record";
  paths = [
    script
    (entry "toggle" "Screen Recording" "Start or stop recording the screen (Super+Alt+V)")
    (entry "pick" "Screen Recording: Choose Source" "Record a different monitor or window")
  ];
  meta = {
    description = "Hardware-encoded screen recording through the ScreenCast portal";
    mainProgram = "screen-record";
    platforms = lib.platforms.linux;
  };
}
