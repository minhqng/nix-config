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

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Controlled `nixos-rebuild boot` (user-authorized) | `PASS` | Staged Gen 9 (`0c94ae1`) via `sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file`; confirmed active in `nixos-rebuild list-generations` and `bootctl list` |
| Default NUN boot (`NUN-*` label) -> Noctalia Greeter (`greetd`) | `PASS` | Booted Gen 9 NUN (`NUN-27.05.20261201.c555305`, Linux `6.18.66`), signed in via `noctalia-greeter`/`greetd` into `umbriel` (`XDG_CURRENT_DESKTOP=umbriel`) |
| GNOME Keyring automatic unlock under `greetd` | `PASS` | `gnome-keyring-daemon` unlocked on login; `org.freedesktop.secrets` active and `secret-tool store/lookup/clear` round-tripped cleanly without prompt |
| Noctalia starts exactly once under `umbriel-session.target` | `PASS` | `noctalia.service`, `umbriel.service`, and `umbriel-session.target` active with zero ordering cycles and zero failed system/user units |
| Alternative GNOME boot (`specialisation.gnome`, `GNOME-*` label) -> GDM | `PENDING` | Entry `NixOS (gnome) (Generation 9 ...)` verified in `bootctl list`; awaiting reboot into `specialisation.gnome` -> GDM -> GNOME Shell |
| Windows 11 firmware boot unaffected | `PENDING` | Dual-boot partitions untouched; awaiting interactive firmware menu boot to Windows Boot Manager and return to NixOS |
| Cross-desktop continuity (`NUN -> GNOME -> NUN`) | `PENDING` | NUN side verified (`/home/minhqng`, `~/.config/mozilla/firefox`, `~/.config/BraveSoftware/Brave-Origin`, unlocked keyring, zero `uinput_proxy`/`fcitx5-lotus-server`); awaiting GNOME round-trip |
| Known-good Generation 7 rollback intact | `PASS` | Generations `1`–`8` retained alongside Gen 9 in `/nix/var/nix/profiles/system` and `bootctl list` (`/boot` `204M`/`4.0G`, `5%`) |

---

## 3. Hardware & Peripherals

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Internal panel `eDP-1` 150% scale & external monitor (`HDMI-1` `VG34VQL3A`) | `PENDING` | `umbriel outputs` verified `eDP-1` (`3072x1920@60`, `1.5x`) & `HDMI-A-1` (`VG34VQL3A`, `3440x1440@59.973`, `1.0x`); awaiting interactive hotplug/disconnect test |
| Intel graphics, VA-API, Vulkan (`glxinfo`, `vulkaninfo`, `vainfo`, `intel_gpu_top`) | `PASS` | Verified `glxinfo -B` (`Mesa Intel(R) Iris(R) Xe Graphics`, `Accelerated: yes`), `vainfo` (`Intel iHD`), `vulkaninfo --summary`, and live `intel_gpu_top` telemetry |
| Wi-Fi (`iwlwifi` AX211) & Bluetooth (`powerOnBoot = false`, headset toggle) | `PENDING` | `wlp0s20f3` connected; `/etc/bluetooth/main.conf` `AutoEnable=false` kept BT off at boot until toggled (`Akko BT5.1` connected, `noctalia msg bluetooth-disable/enable` verified); awaiting BT audio sink & GNOME check |
| Speakers, microphone, webcam (`pw-top`, `v4l2-ctl --list-devices`, `snapshot`) | `PENDING` | `wpctl status`, `pw-top`, and `v4l2-ctl --list-devices` verified zero-error SOF PipeWire audio + `Integrated_Webcam_FHD` (`/dev/video0..1`); awaiting interactive audio playback & `snapshot` capture |
| Touchpad tap-to-click & 3/4-finger Umbriel gestures | `PENDING` | Interactive test of tap, drag, 3-finger workspaces, and 4-finger overview |
| Suspend/resume, lid close, lock before sleep, battery 20m suspend (AC awake) | `PENDING` | Noctalia idle behaviors (`lock` 300s, `screen-off` 600s, `suspend` 1200s) & logind sleep delay inhibit verified active; awaiting physical lid/idle suspend test |
| Power profiles (`powerprofilesctl`), backlight keys, audio keys (`noctalia` OSD) | `PENDING` | `powerprofilesctl` (`performance`, `* balanced`, `power-saver`) & `XF86MonBrightnessUp` OSD dispatch verified; awaiting `XF86*` audio keys & lockscreen key checks |
| USB storage + exFAT/NTFS mount via Luciole & GVfs Trash | `PENDING` | `gvfs` and `udisks2` running; awaiting physical USB drive mount and Trash test in Luciole |
| WebHID active-seat ACL & browser permission prompt | `PENDING` | `getfacl /dev/hidraw0..6` verified `user:minhqng:rw-` active-seat ACL; awaiting browser WebHID permission prompt test |
| Printer/scanner discovery (`avahi-browse`, `lpstat`, `simple-scan`, `system-config-printer`) | `BLOCKED` | `cups` (`localhost:631`, `lpstat -t` running) and `avahi-daemon` active; no physical printer/scanner on LAN at test time |
| Fingerprint unlock (Goodix `27c6:639c`) | `BLOCKED` | Unsupported in pinned `libfprint-1.94.100`; disabled by design |

---

## 4. Desktop Integration, Apps, Input & Dev Stacks

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Umbriel tiling/scrolling/floating, launcher (`Super`), control center (`Super+S`), clipboard (`Super+V`), `Alt+Tab` switcher | `PENDING` | Launcher (`Mod`) & scrolling workspaces (`umbriel workspaces`) observed; remaining interactive keybinds/modes pending |
| Portals (`ScreenCast`, `Screenshot` region+annotate, `Luciole` `FileChooser`) | `PENDING` | `umbriel-portals.conf`, `xdg-desktop-portal` (`umbriel`, `gtk`), `org.freedesktop.impl.portal.desktop.luciole` (`OpenFile`/`SaveFile`/`SaveFiles`), `org.freedesktop.FileManager1`, and `org.freedesktop.secrets` (`org.freedesktop.impl.portal.Secret`) verified; awaiting interactive upload/screen-share/screenshot test |
| Noctalia native Polkit dialog (`pkexec` test) | `PENDING` | `polkit.service` active and `/org/noctalia/PolkitAuthenticationAgent` registered with zero competing agents; awaiting interactive `pkexec true` dialog check |
| Fcitx5 Lotus Telex input across GTK, Qt, Firefox, Brave Origin, VS Code, Ghostty, ONLYOFFICE, Android Studio | `PENDING` | NUN `fcitx5` active with `liblotus.so` (`fcitx5-remote -s lotus` -> `lotus`) & `wayland_v2` ICs (`code`, `ghostty`, `firefox`) without IM env vars or `uinput_proxy`; awaiting interactive Telex typing and GNOME `fcitx5-lotus-server@minhqng` check |
| Browsers (`firefox` default & `brave-origin`) session/cookie/keyring continuity | `PENDING` | `Firefox 161.0` (`~/.config/mozilla/firefox`, default HTTP/HTTPS in `mimeapps.list`) & `Brave Origin 158.1.100.59` (`~/.config/BraveSoftware/Brave-Origin`) verified in NUN; awaiting cross-GNOME check |
| ONLYOFFICE (`onlyoffice-desktopeditors`) + PdfCraft + Mission Center + Podman Desktop | `PENDING` | `onlyoffice-fonts-dir` (275 fonts), `pdfcraft 0.21.1`, `missioncenter 1.2.0`, and `podman-desktop` (Podman + Docker extensions initialized) verified; awaiting interactive document/PDF/telemetry checks |
| Zoom Workplace (`zoom-us`) mic, cam, PipeWire audio, screen share on NUN/GNOME | `PENDING` | `zoom` binary & desktop entry verified; awaiting live meeting/preview test on NUN/GNOME |
| Ghostty (`JetBrainsMono Nerd Font Mono`, size 11) + Starship `catppuccin-powerline` + `fzf`/`zoxide`/`direnv`/`tmux` | `PASS` | Ghostty `1.4.0` running (`wayland_v2` IC confirmed), `starship 1.27.0` (`starship.toml` linked), `fzf`, `zoxide`, `direnv`, `tmux`, and unaliased `ls` verified |
| VS Code (`nixd`, `clangd`, Pylance/Ruff, ShellCheck, LLDB) + mutable settings merge | `PASS` | `~/.config/Code/User/settings.json` preserved user tweaks and deep-merged `"nix.enableLanguageServer": true`, `"nix.serverPath": "nixd"`; `wayland_v2` IC active |
| Android Studio KVM acceleration + ADB device detection (`adb devices`) | `PENDING` | `android-studio` present, `/dev/kvm` accessible (`crw-rw-rw-`), `adb` `37.0.0p1` daemon started cleanly; awaiting GUI AVD check / physical Android device test |
| Docker (`sudo`/group `docker compose` + `docker buildx`), rootless Podman socket (`/run/user/1000/podman/podman.sock`), Podman Desktop recognizing both | `PASS` | `docker run --rm busybox:latest` (`29.9.3`, compose `5.8.0`, buildx `v0.38.1`), rootless `podman run --rm docker.io/library/busybox:latest` (`6.2.1`, `/run/user/1000/podman/podman.sock`), and `podman-desktop` engine initialization verified |
| Virtualization (`virsh list --all`, `virt-manager` connecting to `qemu:///system`, zero pre-provisioned guests) | `PENDING` | `virt-host-validate qemu` passed VMX/KVM/vhost-net/DMAR IOMMU, `virsh -c qemu:///system list --all` shows 0 guests, `virt-manager` `5.1.0` present; awaiting GUI connection check |
| Curated GNOME baseline checks (GDM, Nautilus, GNOME Settings, Weather; no stale NUN units; fallback apps functional) | `PENDING` | Awaiting `specialisation.gnome` boot |

---

## 5. Security, Backup & Deferred Milestones

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Firewall (`iptables -S` / `ss -tuln`), `sshd` inactive, Lotus `uinput_proxy` absent in NUN | `PASS` | `firewall.service` active (`nixos-fw` default-drop; podman DNS + mDNS only), `sshd.service` inactive, listening sockets loopback/mDNS/DHCPv6 only, `id uinput_proxy` absent, `/dev/uinput` `0600 root:root` |
| Btrfs `btrbk-home` snapshot creation (`/.snapshots/home.*`) & selective restore | `PASS` | `btrbk-home.timer` active; `systemctl start btrbk-home.service` created readonly `/.snapshots/home.20261207T1057` and selective `cp -a` restore verified byte-identical via `cmp` |
| Restic encrypted off-device backup & restore drill | `BLOCKED` | External backup destination URL/drive and passphrase not yet provisioned |
| Secure Boot (`lanzaboote` + `sbctl` enrollment + Windows BitLocker verification) | `BLOCKED` | `sbctl status` confirmed Secure Boot disabled / not enrolled (`Setup Mode: Disabled`); deferred to separate user-authorized checkpoint (`docs/runbooks/secure-boot.md`) |
