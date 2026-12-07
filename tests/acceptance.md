# Runtime Acceptance Checklist (`inspiron-7620`)

Status values: `PASS` (verified empirically), `FAIL`, `PENDING` (awaiting approved `nixos-rebuild boot` and interactive testing), `BLOCKED` (missing external hardware/credentials/authorization), `N/A`.

---

## 1. Pre-Activation Automated Checks (Already Verified)

| Check | Status | Evidence / Target |
|---|---|---|
| Source format (`nix fmt -- --fail-on-change`) | `PASS` | Clean across all tracked `.nix` files |
| Static analysis (`statix` & `deadnix`) | `PASS` | Zero errors (`hardware-configuration.nix` excluded) |
| Workflow lint (`actionlint`) | `PASS` | Clean across `.github/workflows/{ci,build,update}.yml` |
| Secret scan (`gitleaks detect --source .`) | `PASS` | Zero leaks across Git history |
| Architecture invariants (`tests/evaluation.nix`) | `PASS` | Verified NUN, GNOME, specialisation isolation & Lanzaboote eval |
| Independent NUN build (`result-nun`) | `PASS` | `21.3 GiB` NAR closure |
| Independent GNOME build (`result-gnome`) | `PASS` | `21.8 GiB` NAR closure (`697.9 MiB` / 190 paths unique over NUN) |
| Combined production build (`result-production`) | `PASS` | `22.0 GiB` NAR closure with `specialisation/gnome` |
| Toolchain smoke (`gcc`/`g++`/Make/CMake/Ninja/GDB/Valgrind/Python 3.15/`uv`/`ruff`/Node 24) | `PASS` | Executed directly against `result-nun` binaries |
| CLI manifest & offline man pages (`MISSING_CMDS=NONE`, `man -w 2 open`) | `PASS` | Verified inside `result-nun` |
| `nix-locate`, `agents` Numtide cache, `nix-ld` ELF test, Starship exact preset, ONLYOFFICE 275 fonts | `PASS` | Verified empirically against built store outputs |
| Unit/Portal/PAM/udev file isolation (`NUN` vs `GNOME`) | `PASS` | Audited built `etc/` & systemd targets in `result-nun`/`result-gnome` |

---

## 2. Boot, Login & Isolation (`NUN -> GNOME -> NUN`)

| Check | Status | Procedure |
|---|---|---|
| Controlled `nixos-rebuild boot` (user-authorized) | `PENDING` | `sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file` |
| Default NUN boot (`NUN-*` label) -> Noctalia Greeter (`greetd`) | `PENDING` | Sign in without autologin; verify desktop session `umbriel` |
| GNOME Keyring automatic unlock under `greetd` | `PENDING` | Check `secret-tool` / Seahorse after NUN login; confirm unlocked |
| Noctalia starts exactly once under `umbriel-session.target` | `PENDING` | `systemctl --user status noctalia.service` |
| Alternative GNOME boot (`specialisation.gnome`, `GNOME-*` label) -> GDM | `PENDING` | Reboot, choose `gnome` specialisation, verify GDM -> GNOME Shell |
| Windows 11 firmware boot unaffected | `PENDING` | Boot Windows Boot Manager via firmware menu, return to NixOS |
| Cross-desktop continuity (`NUN -> GNOME -> NUN`) | `PENDING` | Verify same `/home/minhqng`, Firefox/Brave profiles, unlocked keyring, zero stale NUN/GNOME services |
| Known-good Generation 7 rollback intact | `PENDING` | Confirm Gen 7 remains listed and bootable in `systemd-boot` |

---

## 3. Hardware & Peripherals

| Check | Status | Procedure |
|---|---|---|
| Internal panel `eDP-1` 150% scale & external monitor (`HDMI-1` `VG34VQL3A`) | `PENDING` | Test `umbriel outputs`, hotplug/disconnect `HDMI-1` (`VG34VQL3A`) |
| Intel graphics, VA-API, Vulkan (`glxinfo`, `vulkaninfo`, `vainfo`, `intel_gpu_top`) | `PENDING` | Verify `i915` acceleration & zero software rasterization |
| Wi-Fi (`iwlwifi` AX211) & Bluetooth (`powerOnBoot = false`, headset toggle) | `PENDING` | Toggle Bluetooth in Noctalia & GNOME, connect audio sink |
| Speakers, microphone, webcam (`pw-top`, `v4l2-ctl --list-devices`, `snapshot`) | `PENDING` | Verify SOF PipeWire audio + Microdia camera |
| Touchpad tap-to-click & 3/4-finger Umbriel gestures | `PENDING` | Test tap, drag, 3-finger workspaces, 4-finger overview |
| Suspend/resume, lid close, lock before sleep, battery 20m suspend (AC awake) | `PENDING` | Close lid & wait/trigger idle; verify password-required unlock |
| Power profiles (`powerprofilesctl`), backlight keys, audio keys (`noctalia` OSD) | `PENDING` | Press `XF86*` keys while unlocked and on lockscreen |
| USB storage + exFAT/NTFS mount via Luciole & GVfs Trash | `PENDING` | Insert USB drive, mount in Luciole, move/empty Trash |
| WebHID active-seat ACL & browser permission prompt | `PENDING` | Inspect `getfacl /dev/hidraw*` and test HID device in Chromium/Brave WebHID |
| Printer/scanner discovery (`avahi-browse`, `lpstat`, `simple-scan`, `system-config-printer`) | `BLOCKED` | Blocked if no physical printer/scanner on LAN at test time |
| Fingerprint unlock (Goodix `27c6:639c`) | `BLOCKED` | Unsupported in pinned `libfprint-1.94.100`; disabled by design |

---

## 4. Desktop Integration, Apps, Input & Dev Stacks

| Check | Status | Procedure |
|---|---|---|
| Umbriel tiling/scrolling/floating, launcher (`Super`), control center (`Super+S`), clipboard (`Super+V`), `Alt+Tab` switcher | `PENDING` | Interactive test in NUN |
| Portals (`ScreenCast`, `Screenshot` region+annotate, `Luciole` `FileChooser`) | `PENDING` | Trigger browser upload (Luciole chooser) & OBS/browser screen share |
| Noctalia native Polkit dialog (`pkexec` test) | `PENDING` | Run `pkexec true` in NUN without duplicate Polkit prompts |
| Fcitx5 Lotus Telex input across GTK, Qt, Firefox, Brave Origin, VS Code, Ghostty, ONLYOFFICE, Android Studio | `PENDING` | Test both NUN (`zwp_virtual_keyboard_v1`, zero `uinput`) and GNOME (`fcitx5-lotus-server@minhqng`) |
| Browsers (`firefox` default & `brave-origin`) session/cookie/keyring continuity | `PENDING` | Launch both across NUN and GNOME |
| ONLYOFFICE (`onlyoffice-desktopeditors`) + PdfCraft + Mission Center + Podman Desktop | `PENDING` | Open DOCX/PDF, inspect Unicode/math/emoji/CJK/Vietnamese layout, check CPU/GPU/ZRAM telemetry |
| Zoom Workplace (`zoom-us`) mic, cam, PipeWire audio, screen share on NUN/GNOME | `PENDING` | Test meeting/preview; verify GNOME/browser fallback if NUN screen-share has upstream quirks |
| Ghostty (`JetBrainsMono Nerd Font Mono`, size 11) + Starship `catppuccin-powerline` + `fzf`/`zoxide`/`direnv`/`tmux` | `PENDING` | Open interactive Ghostty shell in NUN & GNOME |
| VS Code (`nixd`, `clangd`, Pylance/Ruff, ShellCheck, LLDB) + mutable settings merge | `PENDING` | Open workspace & repo flake; verify `settings.json` preserved/merged |
| Android Studio KVM acceleration + ADB device detection (`adb devices`) | `PENDING` | Launch Studio AVD check / plug Android device (`udev` `uaccess`) |
| Docker (`sudo`/group `docker compose` + `docker buildx`), rootless Podman socket (`/run/user/1000/podman/podman.sock`), Podman Desktop recognizing both | `PENDING` | `docker run --rm`, `podman run --rm`, connect both sockets in Podman Desktop |
| Virtualization (`virsh list --all`, `virt-manager` connecting to `qemu:///system`, zero pre-provisioned guests) | `PENDING` | Launch `virt-manager`, confirm KVM acceleration |
| Curated GNOME baseline checks (GDM, Nautilus, GNOME Settings, Weather; no stale NUN units; fallback apps functional) | `PENDING` | Run `systemctl --user status` inside GNOME session |

---

## 5. Security, Backup & Deferred Milestones

| Check | Status | Procedure |
|---|---|---|
| Firewall (`nft list ruleset` / `ss -tuln`), `sshd` inactive, Lotus `uinput_proxy` absent in NUN | `PENDING` | Verify live sockets and systemd states post-boot |
| Btrfs `btrbk-home` snapshot creation (`/.snapshots/home.*`) & selective restore | `PENDING` | Wait for `btrbk-home.timer` / trigger `systemctl start btrbk-home`, verify selective `cp` restore |
| Restic encrypted off-device backup & restore drill | `BLOCKED` | External backup destination URL/drive and passphrase not yet provisioned |
| Secure Boot (`lanzaboote` + `sbctl` enrollment + Windows BitLocker verification) | `BLOCKED` | Deferred to separate user-authorized checkpoint (`docs/runbooks/secure-boot.md`) |
