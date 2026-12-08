# Runtime Acceptance Checklist (`inspiron-7620` Consolidated Full GNOME)

Status values: `PASS` (verified empirically), `FAIL`, `PENDING` (awaiting approved boot activation and runtime verification), `BLOCKED` (missing external hardware/credentials/authorization).

---

## 1. Pre-Activation Automated Checks

| Check | Status | Evidence / Target |
|---|---|---|
| Source format (`nix fmt -- --fail-on-change`) | `PASS` | Clean across all tracked `.nix` files |
| Static analysis (`statix` & `deadnix`) | `PASS` | Zero errors (`hardware-configuration.nix` excluded) |
| Workflow lint (`actionlint`) | `PASS` | Clean across `.github/workflows/{ci,build,update}.yml` |
| Secret scan (`gitleaks detect --source .`) | `PASS` | Zero leaks across Git history |
| Architecture invariants (`tests/evaluation.nix`) | `PASS` | `45` pure evaluation assertions passed (GNOME consolidation, NUN removal, Fcitx5 `uinput_proxy`, Atelier Ghostty/Fastfetch, Lanzaboote eval) |
| Consolidated GNOME build (`result`) | `PASS` | `21.8 GiB` NAR closure (`2072` paths; `-114` paths / `-247.1 MiB` vs prior Gen 17 NUN; `-144 B` vs prior `result-gnome`) |
| Ghostty config validation (`ghostty +validate-config`) | `PASS` | Validated generated `0.96` / `background-blur = false` config with zero errors |

---

## 2. Boot, Login & Clean GNOME Consolidation (Generation 18, `5f0e222`, Linux `7.3.7`)

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Controlled `nixos-rebuild boot` (user-authorized) | `PASS` | Staged and booted cleanly as Generation 18 (`/run/booted-system` == `/run/current-system` == `/nix/store/2hp5qyv668j72fwrg1c3jgyzzrh0anwy-nixos-system-inspiron-7620-27.05.20261201.c555305`) |
| GDM (`display-manager.service`) -> GNOME Shell (`wayland-0`) | `PASS` | `display-manager.service` (`gdm-51.2`) active, `XDG_CURRENT_DESKTOP=GNOME`, `DESKTOP_SESSION=gnome`, `XDG_SESSION_TYPE=wayland`, `WAYLAND_DISPLAY=wayland-0`, zero failed system/user units |
| Zero NUN ecosystem services, units, portals, or binaries | `PASS` | Zero `umbriel`/`noctalia`/`luciole`/`greetd`/`nix-config-state`/`noctalia-state-*` processes, system/user units, binaries, `/etc` files, or NUN portals |
| GNOME Keyring automatic unlock & `gcr-ssh-agent` | `PASS` | `gkr-pam` unlocked login keyring via GDM (`org.freedesktop.secrets` `Locked = (<false>,)`); `gcr-ssh-agent.socket`/`.service` active (`SSH_AUTH_SOCK=/run/user/1000/gcr/ssh`, `ED25519` key loaded) |
| Windows 11 firmware boot & dual-boot partitions intact | `PASS` | `nvme0n1p1`–`p4` (`WIN_OS` / recovery) untouched; `Boot0001* Windows Boot Manager` and `Boot0004* Linux Boot Manager` intact in `efibootmgr` |

---

## 3. Hardware, Desktop, Applications & Infrastructure

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Displays, Intel Iris Xe (`i915`), VA-API, Vulkan | `PASS` | `i915` (`00:02.0`), OpenGL `4.6` (Mesa `26.3.1`), VA-API `1.24` (`iHD_drv_video.so` `26.3.5`), Vulkan `1.4.363`, `eDP-1` (`3072x1920@60.001 Hz`, scale `1.5`); external `HDMI-A-1` / `DP-1..2` disconnected at test time |
| Networking, Bluetooth (`AutoEnable=false`), PipeWire/audio, webcam, power | `PASS` | Wi-Fi `wlp0s20f3` connected (`ANHNT5G`), BT `Powered: no` (`AutoEnable=false`), `pipewire` `1.6.11` + `pipewire-pulse` + `wireplumber` active, `/dev/video0..1` present, `powerprofilesctl` `balanced` (`intel_pstate` + `platform_profile`) |
| Fcitx5 Lotus (`fcitx5-lotus-server@minhqng.service` via `uinput_proxy`) | `PASS` | `fcitx5-lotus-server@minhqng.service` active as `uinput_proxy` (`uid=989`, `gid=174(input)`), `minhqng` excluded from `input`, `/dev/uinput` present, `GTK_IM_MODULE`/`QT_IM_MODULE=fcitx`, `fcitx5-remote -s lotus` switches `keyboard-us -> lotus -> keyboard-us` |
| XDG Portals (`gnome`, `gtk`, `gnome-keyring`) & Nautilus | `PASS` | `xdg-desktop-portal`, `xdg-desktop-portal-gnome`, and `xdg-desktop-portal-gtk` active; `GNOME nautilus 51.1` present without NUN portals |
| Preserved apps & user data (Firefox, Brave Origin, VS Code, ONLYOFFICE, PdfCraft, Mission Center, Podman Desktop, Zoom) | `PASS` | All binaries present (`firefox`, `brave-origin`, `code`, `onlyoffice-desktopeditors`, `pdfcraft`, `missioncenter`, `podman-desktop`, `zoom`) and preserved paths intact (`~/.config/mozilla/firefox`, `~/.config/BraveSoftware/Brave-Origin`, `~/.config/Code/User/settings.json`, `~/.vscode/argv.json`, `~/.config/dconf/user`, `~/.config/monitors.xml`, `~/.config/mimeapps.list`, `~/.local/share/keyrings`, `~/.config/fcitx5`, `~/.config/antigravity`, `~/.local/bin/agy`) |
| Atelier Ghostty (`0.96`, `background-blur = false`, `ctrl+alt+{h,j,k,l}`) + Fastfetch (`ff` / `fffull`) | `PASS` | Live `~/.config/ghostty/config` validated with `ghostty +validate-config` (`0.96`, `background-blur = false`, `ctrl+alt+{h,j,k,l}`); `ff --compact` and `fffull` render `GNOME 51.1` / `Mutter · Wayland` / `Gen 18 (booted · active)` cleanly |
| Containers & virtualization (Docker, rootless Podman, libvirt/KVM, `virt-manager`) | `PASS` | `docker.socket` active (`docker.service` disabled on boot, `docker info` `29.9.3`), rootless `podman` (`true netavark`), `/dev/kvm`, `libvirtd` socket-activated (`virsh list --all` clean, zero guests), `virt-manager` present |
| Security, firewall (`nixos-fw`), `sshd` off, WebHID `uaccess`, `btrbk` snapshots | `PASS` | `firewall.service` active, `sshd.service` inactive, `/dev/hidraw0..1` granted `user:minhqng:rw-` via `70-webhid-uaccess.rules`, `btrbk-home.timer` active with snapshots in `/.snapshots` |
| Printer/scanner discovery (`avahi`, `cups`) | `BLOCKED` | No physical printer/scanner on LAN at test time |
| Fingerprint unlock (Goodix `27c6:639c`) | `BLOCKED` | Unsupported in `libfprint-1.94.100` |
| Secure Boot (`lanzaboote`) & Restic automated timer | `BLOCKED` | Deferred pending user-authorized key enrollment / external backup target |

---

## 4. Post-Verification Cleanup (Completed After Runtime Verification)

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Residual NUN system/user files removed | `PASS` | Removed `~/.config/luciole`, `~/.local/state/{noctalia*,luciole,nix-config-state}`, `~/.cache/{noctalia,umbriel,luciole}`, `~/.config/ghostty/{themes/noctalia,config.tmp.*}`, `/var/lib/noctalia-greeter`, `result-{gnome,nun,production}`, and the `state/inspiron-7620` worktree/branch |
| Obsolete NUN system generations removed & GC completed | `PASS` | Deleted Generations `1`–`17`, synced `/boot/loader/entries/` via `switch-to-configuration boot` (retaining Generation `18` consolidated GNOME), and ran `nix-collect-garbage` (`8173` store paths deleted, `5.6 GiB` freed; zero `noctalia`/`umbriel`/`luciole` paths remaining in `/nix/store`) |
