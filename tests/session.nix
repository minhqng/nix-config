{ inputs, pkgs }:

# What the VM tests share: a machine with the workstation modules (everything except this
# laptop's disks), and the start of a test script that boots it, signs in through the real
# Dux Greeter with the keyboard, and waits for the niri + Dux session. Rendering is software
# (llvmpipe), so the tests prove integration, not GPU paths.
let
  user = "minhqng";
  password = "vm-test-only";
  # A wallpaper as Dux Shell records it, set before signing in.
  wallpaper = "${pkgs.nixos-icons}/share/icons/hicolor/256x256/apps/nix-snowflake.png";
in
{
  inherit user password wallpaper;

  # The nodes instantiate nixpkgs themselves so the repository overlay and the unfree
  # allowlist (modules/nixos/core/nixpkgs.nix) apply exactly as on the laptop.
  node = {
    pkgsReadOnly = false;
    specialArgs = { inherit inputs; };
  };

  machine = {
    imports = [
      ../modules/nixos
      # Dux Shell opens What's New once for every release line, on a slow machine only after a
      # minute or two, over whatever is being tested. This says that it has been seen.
      (
        { lib, pkgs, ... }:
        {
          home-manager.users.${user}.workstation.seed.".config/dms/.changelog-${lib.versions.majorMinor pkgs.dux-shell.version}".source =
            pkgs.emptyFile;
        }
      )
    ];

    workstation.user = {
      name = user;
      fullName = "Test User";
    };
    users.users.${user}.password = password;

    # Nobody looks up manual pages here, and indexing them takes half a minute per machine.
    documentation.man.cache.enable = pkgs.lib.mkForce false;

    # Single-user systems show a pointer-driven account picker by default; the greeter's
    # documented override selects keyboard username entry so the test can type.
    environment.sessionVariables = {
      DMS_GREET_REMEMBER_LAST_USER = "false";
      # The VM's virtio GPU has no 3D (no virgl in the build sandbox) and Mesa does not fall
      # back on its own: niri finds "no allocator" and shows nothing. The loader override
      # gives niri's GBM allocator kms_swrast; forced software rendering sends Wayland
      # clients down Mesa's wl_shm llvmpipe path, which is checked first (with the override
      # alone, clients crash in eglSwapBuffers).
      MESA_LOADER_DRIVER_OVERRIDE = "kms_swrast";
      LIBGL_ALWAYS_SOFTWARE = "1";
    };

    virtualisation = {
      memorySize = 8192;
      cores = 4;
      diskSize = 8192;
      qemu.options = [
        "-vga none"
        "-device virtio-gpu-pci,xres=1920,yres=1200"
      ];
    };

    system.stateVersion = "26.11";
  };

  signIn = ''
    import json
    import shlex
    from datetime import timedelta

    def user_cmd(cmd: str) -> str:
        """Shell command running cmd as the user inside the graphical session environment."""
        session_env = (
            "export XDG_RUNTIME_DIR=/run/user/$(id -u); "
            "eval \"$(systemctl --user show-environment 2>/dev/null | "
            "grep -E '^(WAYLAND_DISPLAY|NIRI_SOCKET|DISPLAY|XDG_CURRENT_DESKTOP)=' | sed 's/^/export /')\"; "
        )
        return f"su -l ${user} -s /bin/sh -c {shlex.quote(session_env + cmd)}"

    def as_user(cmd: str) -> str:
        return machine.succeed(user_cmd(cmd))

    def wait_as_user(cmd: str, timeout: int = 120) -> str:
        return machine.wait_until_succeeds(user_cmd(cmd), timeout=timedelta(seconds=timeout))

    def wait_user_unit(unit: str, timeout: int = 180) -> None:
        wait_as_user(f"systemctl --user is-active --quiet {unit}", timeout)

    with subtest("boot to the Dux Greeter"):
        machine.wait_for_unit("greetd.service")
        machine.wait_until_succeeds("pgrep -u dms-greeter niri", timeout=timedelta(minutes=2))
        # The greeter's interface: dms-greeter itself with the Qt runtime loaded (`qs -p`).
        machine.wait_until_succeeds(
            "pgrep -u dms-greeter -f 'libexec/dms-greeter qs '", timeout=timedelta(minutes=2)
        )
        machine.sleep(timedelta(seconds=15))
        machine.screenshot("01-greeter")

    with subtest("sign in with the keyboard"):
        session_state = json.dumps({"wallpaperPath": "${wallpaper}"})
        machine.succeed(
            "su -l ${user} -s /bin/sh -c "
            + shlex.quote(
                "mkdir -p ~/.local/state/dms && echo "
                + shlex.quote(session_state)
                + " > ~/.local/state/dms/session.json"
            )
        )
        machine.send_chars("${user}\n", delay=timedelta(milliseconds=100))
        machine.sleep(timedelta(seconds=3))
        machine.send_chars("${password}\n", delay=timedelta(milliseconds=100))
        wait_user_unit("niri.service")
        wait_user_unit("graphical-session.target")

  '';
}
