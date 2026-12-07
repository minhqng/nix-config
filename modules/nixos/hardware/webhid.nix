{ pkgs, ... }:

let
  # Ordered immediately after 70-uaccess.rules and before 71-seat.rules / 73-seat-late.rules
  # so logind applies active-seat ACLs to generic hidraw devices without overriding FIDO/smartcard/wallet rules.
  # Trade-off: active-seat processes gain broad hidraw access rather than per-VID/PID allowlisting.
  webhidUdevRules = pkgs.writeTextDir "lib/udev/rules.d/70-webhid-uaccess.rules" ''
    ACTION=="add|change", SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ENV{ID_SECURITY_TOKEN}!="1", ENV{ID_SMARTCARD_READER}!="1", ENV{ID_HARDWARE_WALLET}!="1", TAG+="uaccess"
  '';
in
{
  services.udev.packages = [ webhidUdevRules ];
}
