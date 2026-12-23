{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  coreutils,
  ffmpeg-headless,
  gpu-screen-recorder,
  jq,
  pipewire,
  tileIcon,
  util-linux,
  wf-recorder,
  wl-screenrec,
  xdg-user-dirs,
}:

# `dms`, `niri` and `systemctl` are deliberately taken from the session PATH, as in
# display-mode: their IPC must match the running shell, compositor and user manager. Only the
# plain gpu-screen-recorder is used; portal capture needs neither the
# programs.gpu-screen-recorder module nor its cap_sys_admin helper (gsr-kms-server), which
# serve direct KMS capture.
let
  script = writeShellApplication {
    name = "screen-record";
    runtimeInputs = [
      coreutils
      ffmpeg-headless
      gpu-screen-recorder
      jq
      pipewire # pw-dump, pw-link
      util-linux # flock
      wf-recorder # only if the GPU cannot encode
      wl-screenrec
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
      icon = "screen-record";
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
    (entry "region" "Screen Recording: Area" "Record a part of the screen")
    (entry "screen" "Screen Recording: This Screen" "Record the monitor in use")
    (tileIcon {
      name = "screen-record";
      drawing = ''<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="3.5"/>'';
    })
  ];
  meta = {
    description = "Hardware-encoded recording of a screen, a window or an area for niri";
    mainProgram = "screen-record";
    platforms = lib.platforms.linux;
  };
}
