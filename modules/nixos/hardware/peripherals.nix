{ config, pkgs, ... }:

let
  # Ordered right after systemd's 70-uaccess.rules and before 71-seat.rules so logind
  # applies active-seat ACLs to generic hidraw nodes (WebHID keyboard/mouse configurators
  # in Brave). Security keys, smartcards and wallets keep their dedicated rules.
  #
  # Not the interfaces that keystrokes come from: a program that may read one can log every
  # password typed. They are known by their report descriptor, which names the usage page of
  # keys ("05 07", or "06 07 00" in its long form) or calls itself a keyboard ("05 01 09 06"). A
  # keyboard's configuration interface (VIA, Vial) is a separate one with neither. When the
  # descriptor cannot be read, the rule does not match and the node stays closed. Logitech's
  # receivers pass on what their keyboards type through an interface that does not say so, and
  # stay closed as a whole.
  webhidUaccessRules = pkgs.writeTextDir "lib/udev/rules.d/70-webhid-uaccess.rules" ''
    ACTION=="remove", GOTO="webhid_end"
    SUBSYSTEM!="hidraw", GOTO="webhid_end"
    ENV{ID_SECURITY_TOKEN}=="1", GOTO="webhid_end"
    ENV{ID_SMARTCARD_READER}=="1", GOTO="webhid_end"
    ENV{ID_HARDWARE_WALLET}=="1", GOTO="webhid_end"
    DRIVERS=="logitech-djreceiver", GOTO="webhid_end"
    PROGRAM=="${pkgs.coreutils}/bin/od -An -v -tx1 -w4096 /sys%p/device/report_descriptor", RESULT!="*05 07*|*06 07 00*|*05 01 09 06*", TAG+="uaccess"
    LABEL="webhid_end"
  '';

  # Access to touchpads for the user at the seat, for the gestures niri has no setting for
  # (touchpad-gestures, modules/home/desktop/session.nix, which only reads). Keyboards and
  # mice stay closed, unlike with the `input` group, which security.nix rules out.
  # ID_INPUT_TOUCHPAD is set by 50-udev-default.rules.
  touchpadUaccessRules = pkgs.writeTextDir "lib/udev/rules.d/70-touchpad-uaccess.rules" ''
    ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_TOUCHPAD}=="1", TAG+="uaccess"
  '';
in
{
  services.udev.packages = [
    webhidUaccessRules
    touchpadUaccessRules
  ];

  # udev applies its rules when a device appears, so the built-in touchpad would get this one
  # with the next boot only. (nixpkgs' trackpoint module does the same.)
  systemd.services.touchpad-access = {
    description = "Apply the access rule to the touchpad";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udevd.service" ];
    restartTriggers = [ touchpadUaccessRules ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${config.systemd.package}/bin/udevadm trigger --subsystem-match=input --property-match=ID_INPUT_TOUCHPAD=1";
    };
  };

  # DDC/CI access for external-monitor brightness (group created by hardware.i2c).
  users.users.${config.workstation.user.name}.extraGroups = [ "i2c" ];

  # Removable media, MTP phones, cameras and network shares for Dux Files (udisks2 + gvfs).
  services = {
    udisks2.enable = true;
    gvfs.enable = true;
  };
}
