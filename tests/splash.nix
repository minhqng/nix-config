{ inputs, pkgs, ... }:

# The boot splash, measured from screenshots. A VM with the panel's resolution shows the
# splash; then a second, wider GPU appears while it runs (its driver is bound only then),
# the way i915 (with an external display) replaces the firmware framebuffer a moment after
# Plymouth starts on the laptop. On both displays the logo must sit exactly where a centred
# frame puts it.
pkgs.testers.runNixOSTest {
  name = "splash";
  globalTimeout = 600;

  node.specialArgs = { inherit inputs; };
  extraPythonPackages = p: [
    p.numpy
    p.pillow
  ];

  nodes.machine = {
    imports = [ ../modules/nixos/core/boot.nix ];
    virtualisation.qemu.options = [
      "-vga none"
      "-device virtio-gpu-pci,id=panel,xres=3072,yres=1920"
      # QEMU cannot hot-plug a GPU; this one is attached from the start and unbound below.
      "-device virtio-gpu-pci,id=external,xres=3440,yres=1440,addr=0x10"
    ];
  };

  testScript =
    { nodes, ... }:
    let
      inherit (nodes.machine.boot) plymouth;
    in
    ''
      import os
      from datetime import timedelta
      from pathlib import Path

      import numpy as np
      from PIL import Image

      theme = Path("${builtins.head plymouth.themePackages}/share/plymouth/themes/${plymouth.theme}")

      def content_box(pixels):
          """(left, top, right, bottom) of what differs from the background (the corner)."""
          differs = np.abs(pixels - pixels[0, 0]).max(axis=2) > 12
          rows = np.flatnonzero(differs.any(axis=1))
          cols = np.flatnonzero(differs.any(axis=0))
          if len(rows) == 0:
              return None
          return (int(cols[0]), int(rows[0]), int(cols[-1]) + 1, int(rows[-1]) + 1)

      frame = np.asarray(Image.open(theme / "frame-1.png").convert("RGB")).astype(int)
      frame_h, frame_w = frame.shape[:2]
      logo = content_box(frame)

      def expect_centred(name, size, grab):
          """The logo's box on a display of `size` is the frame's, placed at the centre."""
          w, h = size
          x, y = (w - frame_w) // 2, (h - frame_h) // 2
          want = (logo[0] + x, logo[1] + y, logo[2] + x, logo[3] + y)
          # Looked for around the centred frame (wide enough to see it displaced, but not
          # the text at the bottom right).
          left, top = max(0, x - 250), max(0, y - 150)
          got = None
          # Glitched frames (6 of 48) tear and shift the logo: wait for a clean one.
          for attempt in range(15):
              pixels = grab(f"{name}-{attempt}")
              assert pixels.shape[:2] == (h, w), f"{name}: display is {pixels.shape[1]}x{pixels.shape[0]}"
              box = content_box(pixels[top : y + frame_h + 150, left : x + frame_w + 250])
              got = box and (box[0] + left, box[1] + top, box[2] + left, box[3] + top)
              if got and max(abs(a - b) for a, b in zip(got, want)) <= 3:
                  return
              machine.sleep(timedelta(milliseconds=450))
          raise Exception(f"{name}: logo at {got}, a centred frame puts it at {want}")

      def panel(name):
          machine.screenshot(name)
          return np.asarray(Image.open(os.path.join(machine.out_dir, f"{name}.png")).convert("RGB")).astype(int)

      def external(name):
          path = os.path.join(machine.out_dir, f"{name}.ppm")
          machine.send_monitor_command(f"screendump {path} external 0")
          return np.asarray(Image.open(path).convert("RGB")).astype(int)

      external_gpu = "0000:00:10.0"
      connectors = "test $(ls -d /sys/class/drm/card*-* | wc -l) -eq "

      machine.wait_for_unit("multi-user.target")
      machine.succeed(f"echo {external_gpu} > /sys/bus/pci/drivers/virtio-pci/unbind")
      machine.wait_until_succeeds(connectors + "1")

      with subtest("splash is centred on the panel"):
          machine.execute("plymouth quit")
          machine.wait_until_fails("plymouth --ping")
          # A service, as at boot (started from the test's shell it gets no udev events, so
          # it would never see the second display), on tty1 only (on the serial console it
          # would cut off the test's own log).
          machine.succeed(
              "systemd-run --unit=splash plymouthd --no-daemon --mode=boot"
              " --pid-file=/run/plymouth/pid --tty=tty1 --ignore-serial-consoles"
          )
          machine.wait_until_succeeds("plymouth --ping")
          machine.succeed("plymouth show-splash")
          machine.sleep(timedelta(seconds=2))
          expect_centred("panel", (3072, 1920), panel)

      with subtest("still centred after a wider display appears"):
          machine.succeed(f"echo {external_gpu} > /sys/bus/pci/drivers/virtio-pci/bind")
          machine.wait_until_succeeds(connectors + "2")
          machine.sleep(timedelta(seconds=3))
          expect_centred("panel-with-external", (3072, 1920), panel)
          expect_centred("external", (3440, 1440), external)
          machine.succeed("plymouth --ping")
    '';
}
