{
  lib,
  writeShellApplication,
  coreutils,
  jq,
  systemd,
  udisks,
  util-linux,
}:

# `dms` and `dfiles` are deliberately taken from the session PATH, as in display-mode.
writeShellApplication {
  name = "removable-drives";
  runtimeInputs = [
    coreutils
    jq
    systemd # udevadm
    udisks
    util-linux # lsblk
  ];
  text = builtins.readFile ./removable-drives.sh;
  meta = {
    description = "Notifications for plugged-in drives, with a button that opens them in Dux Files";
    platforms = lib.platforms.linux;
  };
}
