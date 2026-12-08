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
| Consolidated GNOME build (`result`) | `PASS` | `21.8 GiB` NAR closure (`2072` paths; `-114` paths / `-247.1 MiB` vs active Gen 17 NUN; `-144 B` vs prior `result-gnome`) |
| Ghostty config validation (`ghostty +validate-config`) | `PASS` | Validated generated `0.96` / `background-blur = false` config with zero errors |

---

## 2. Boot, Login & Clean GNOME Consolidation

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Controlled `nixos-rebuild boot` (user-authorized) | `PENDING` | Stage consolidated GNOME generation and confirm `bootctl list` |
| GDM (`display-manager.service`) -> GNOME Shell (`wayland-0`) | `PENDING` | Verify `XDG_CURRENT_DESKTOP=GNOME`, zero failed system/user units |
| Zero NUN ecosystem services, units, portals, or binaries | `PENDING` | Verify `umbriel`, `noctalia`, `luciole`, `greetd`, `nix-config-state`, and `noctalia-state-*` completely absent |
| GNOME Keyring automatic unlock & `gcr-ssh-agent` | `PENDING` | Verify `org.freedesktop.secrets` unlocked via GDM PAM (`secret-tool`) and `SSH_AUTH_SOCK` |
| Windows 11 firmware boot & dual-boot partitions intact | `PENDING` | Confirm `nvme0n1p1`–`p4` untouched and `Boot0001* Windows Boot Manager` intact in `efibootmgr` |

---

## 3. Hardware, Desktop, Applications & Infrastructure

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Displays, Intel Iris Xe (`i915`), VA-API, Vulkan | `PENDING` | Verify `i915`, `glxinfo -B`, `vainfo`, `vulkaninfo`, `eDP-1` / connected displays |
| Networking, Bluetooth (`AutoEnable=false`), PipeWire/audio, webcam, power | `PENDING` | Verify Wi-Fi, BT `Powered: no`, PipeWire/WirePlumber, `/dev/video0..1`, `powerprofilesctl` |
| Fcitx5 Lotus (`fcitx5-lotus-server@minhqng.service` via `uinput_proxy`) | `PENDING` | Verify `uinput_proxy` active, `minhqng` excluded from `input`, `fcitx5-remote -s lotus` |
| XDG Portals (`gnome`, `gtk`, `gnome-keyring`) & Nautilus | `PENDING` | Verify `xdg-desktop-portal-gnome` / `gtk` and `nautilus` without NUN portals |
| Preserved apps & user data (Firefox, Brave Origin, VS Code, ONLYOFFICE, PdfCraft, Mission Center, Podman Desktop, Zoom) | `PENDING` | Verify profiles, mutable VS Code settings, and binaries |
| Atelier Ghostty (`0.96`, `background-blur = false`, `ctrl+alt+{h,j,k,l}`) + Fastfetch (`ff` / `fffull`) | `PENDING` | Validate live `~/.config/ghostty` and `~/.config/fastfetch` symlinks + commands |
| Containers & virtualization (Docker, rootless Podman, libvirt/KVM, `virt-manager`) | `PENDING` | Verify `docker`, rootless `podman`, `/dev/kvm`, `virsh` |
| Security, firewall (`nixos-fw`), `sshd` off, WebHID `uaccess`, `btrbk` snapshots | `PENDING` | Verify `firewall.service`, `sshd` inactive, `/dev/hidraw*` ACL, `btrbk-home.timer` |
| Printer/scanner discovery (`avahi`, `cups`) | `BLOCKED` | No physical printer/scanner on LAN at test time |
| Fingerprint unlock (Goodix `27c6:639c`) | `BLOCKED` | Unsupported in `libfprint-1.94.100` |
| Secure Boot (`lanzaboote`) & Restic automated timer | `BLOCKED` | Deferred pending user-authorized key enrollment / external backup target |

---

## 4. Post-Verification Cleanup (Only After Runtime Verification)

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Residual NUN system/user files removed | `PENDING` | Remove `~/.config/{noctalia,umbriel,luciole}`, `~/.local/state/{noctalia*,luciole,nix-config-state}`, `~/.cache/{noctalia,umbriel,luciole}`, `~/.config/ghostty/{themes/noctalia,config.tmp.*}`, `/var/lib/noctalia-greeter` |
| Obsolete NUN system generations removed & GC completed | `PENDING` | Only after user approval following verified GNOME runtime |
