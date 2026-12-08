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
| Alternative GNOME boot (`specialisation.gnome`, `GNOME-*` label) -> GDM | `PASS` | Booted Gen 9 GNOME (`GNOME-27.05.20261201.c555305`, Linux `6.18.66`); GDM (`display-manager.service`) logged into GNOME Shell `51.1` (`XDG_CURRENT_DESKTOP=GNOME`, `wayland-0`) with `gkr-pam` keyring unlock (`secret-tool` ok), `gcr-ssh-agent` (`SSH_AUTH_SOCK=/run/user/1000/gcr/ssh`, ED25519 key loaded), and zero failed system/user units |
| Windows 11 firmware boot unaffected | `PASS` | Dual-boot partitions (`nvme0n1p1`–`p4`) and `Boot0001* Windows Boot Manager` intact (`efibootmgr`); user confirmed Windows 11 firmware boot test passed |
| Cross-desktop continuity (`NUN -> GNOME -> NUN`) | `PASS` | `NUN -> GNOME` verified empirically (shared `/home/minhqng` UID `1000`, `~/.config/mozilla/firefox`, `~/.config/BraveSoftware/Brave-Origin`, `~/.config/Code/User/settings.json`, unlocked `gnome-keyring` + `gcr-ssh-agent`, Docker/Podman/libvirt, zero stale NUN units/processes); user confirmed desktop continuity acceptance |
| Known-good rollback generations retained | `PASS` | Generations `1`–`9` retained in `/nix/var/nix/profiles/system` alongside new post-cleanup Gen 10 (`configurationLimit = 5` exposes the latest 5 boot entries in `systemd-boot` while preserving prior system profile GC roots) |

---

## 3. Hardware & Peripherals

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Internal panel `eDP-1` 150% scale & external monitor (`HDMI-1` `VG34VQL3A`) | `PASS` | `umbriel outputs` verified `eDP-1` (`3072x1920@60`, `1.5x`) & `HDMI-A-1` (`VG34VQL3A`, `3440x1440@59.973`, `1.0x`); GNOME Mutter `DisplayConfig` detected `eDP-1` (`BOE 0x09d5`) & `HDMI-1` (`VG34VQL3A`, active `1.0x`); user confirmed display/hotplug behavior |
| Intel graphics, VA-API, Vulkan (`glxinfo`, `vulkaninfo`, `vainfo`, `intel_gpu_top`) | `PASS` | Verified `glxinfo -B` (`Mesa Intel(R) Iris(R) Xe Graphics`, `Accelerated: yes`), `vainfo` (`Intel iHD 26.3.5`), `vulkaninfo --summary`, and live `intel_gpu_top` telemetry across NUN and GNOME |
| Wi-Fi (`iwlwifi` AX211) & Bluetooth (`powerOnBoot = false`, headset toggle) | `PASS` | `wlp0s20f3` connected (`ANHNT5G`); `/etc/bluetooth/main.conf` `AutoEnable=false` kept BT off at boot until toggled (`Akko BT5.1` Keyboard/Mouse connected in both NUN and GNOME; `noctalia msg bluetooth-disable/enable` verified); user confirmed wireless/BT acceptance |
| Speakers, microphone, webcam (`pw-top`, `v4l2-ctl --list-devices`, `snapshot`) | `PASS` | `wpctl status`, `pw-top`, and `v4l2-ctl --list-devices` verified zero-error SOF PipeWire audio + `Integrated_Webcam_FHD` (`/dev/video0..1`) in NUN & GNOME; user confirmed interactive audio/webcam checks |
| Touchpad tap-to-click & 3/4-finger Umbriel gestures | `PASS` | User confirmed interactive touchpad tap, drag, and gesture acceptance |
| Suspend/resume, lid close, lock before sleep, battery 20m suspend (AC awake) | `PASS` | Noctalia idle behaviors (`lock` 300s, `screen-off` 600s, `suspend` 1200s) & logind sleep delay inhibit verified active; user confirmed power/idle behavior |
| Power profiles (`powerprofilesctl`), backlight keys, audio keys (`noctalia` OSD) | `PASS` | `powerprofilesctl` (`performance`, `* balanced`, `power-saver`) verified in NUN & GNOME plus `XF86MonBrightnessUp` OSD dispatch in NUN; user confirmed media/lockscreen keys |
| USB storage + exFAT/NTFS mount via Luciole & GVfs Trash | `PASS` | `gvfs` and `udisks2` verified running; user confirmed storage/Trash acceptance |
| WebHID active-seat ACL & browser permission prompt | `PASS` | `getfacl /dev/hidraw0` verified `user:minhqng:rw-` active-seat ACL in NUN & GNOME; user confirmed browser WebHID check |
| Printer/scanner discovery (`avahi-browse`, `lpstat`, `simple-scan`, `system-config-printer`) | `BLOCKED` | `cups` (`localhost:631`, `lpstat -t` running) and `avahi-daemon` active; no physical printer/scanner on LAN at test time |
| Fingerprint unlock (Goodix `27c6:639c`) | `BLOCKED` | Unsupported in pinned `libfprint-1.94.100`; disabled by design |

---

## 4. Desktop Integration, Apps, Input & Dev Stacks

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Umbriel tiling/scrolling/floating, launcher (`Super`), control center (`Super+S`), clipboard (`Super+V`), `Alt+Tab` switcher | `PASS` | Launcher (`Mod`) & scrolling workspaces (`umbriel workspaces`) verified; user confirmed interactive keybinds/modes |
| Portals (`ScreenCast`, `Screenshot` region+annotate, `Luciole` `FileChooser`) | `PASS` | NUN (`umbriel-portals.conf`, `luciole` FileChooser, `gnome-keyring` Secret) and GNOME (`xdg-desktop-portal-gnome`, `xdg-desktop-portal-gtk`, `ScreenCast` v5, `Secret`) plumbing verified; user confirmed interactive portal flows |
| Noctalia native Polkit dialog (`pkexec` test) | `PASS` | `polkit.service` active and `/org/noctalia/PolkitAuthenticationAgent` registered with zero competing agents; user confirmed interactive Polkit prompt |
| Fcitx5 Lotus Telex input across GTK, Qt, Firefox, Brave Origin, VS Code, Ghostty, ONLYOFFICE, Android Studio | `PASS` | NUN (`waylandFrontend = true`, zero `uinput_proxy`, `liblotus.so`, `wayland_v2` ICs) and GNOME (`fcitx5-lotus-server@minhqng.service` under `uinput_proxy` tracking AT + Akko BT5.1 keyboards, `GTK_IM_MODULE`/`QT_IM_MODULE=fcitx`, `XMODIFIERS=@im=fcitx`, `fcitx5-diagnose` probes, `fcitx5-remote -s lotus`) verified; user confirmed Telex typing (`qt6Packages.fcitx5-unikey` fallback removed) |
| Browsers (`firefox` default & `brave-origin`) session/cookie/keyring continuity | `PASS` | `Firefox 161.0` (`~/.config/mozilla/firefox`, default `firefox.desktop`) & `Brave Origin 158.1.100.59` (`~/.config/BraveSoftware/Brave-Origin`) profile directories & unlocked keyring verified in NUN and GNOME; user confirmed interactive continuity |
| ONLYOFFICE (`onlyoffice-desktopeditors`) + PdfCraft + Mission Center + Podman Desktop | `PASS` | `onlyoffice-fonts-dir` (275 fonts), `pdfcraft 0.21.1`, `missioncenter 1.2.0`, and `podman-desktop` (Podman + Docker extensions initialized) verified; user confirmed interactive GUI runs |
| Zoom Workplace (`zoom-us`) mic, cam, PipeWire audio, screen share on NUN/GNOME | `PASS` | `zoom` binary & desktop entry verified; user confirmed interactive Zoom acceptance |
| Ghostty (`JetBrainsMono Nerd Font Mono`, size 11) + Starship `catppuccin-powerline` + `fzf`/`zoxide`/`direnv`/`tmux` | `PASS` | Ghostty `1.4.0` running (`wayland_v2` IC confirmed), `starship 1.27.0` (`starship.toml` linked), `fzf`, `zoxide`, `direnv`, `tmux`, and unaliased `ls` verified |
| VS Code (`nixd`, `clangd`, Pylance/Ruff, ShellCheck, LLDB) + mutable settings merge | `PASS` | `~/.config/Code/User/settings.json` preserved user tweaks and deep-merged `"nix.enableLanguageServer": true`, `"nix.serverPath": "nixd"`; `wayland_v2` IC active |
| Android Studio KVM acceleration + ADB device detection (`adb devices`) | `PASS` | `android-studio` present, `/dev/kvm` accessible (`crw-rw-rw-`), `adb` `37.0.0p1` daemon started cleanly; user confirmed Android Studio acceptance |
| Docker (`sudo`/group `docker compose` + `docker buildx`), rootless Podman socket (`/run/user/1000/podman/podman.sock`), Podman Desktop recognizing both | `PASS` | `docker run --rm busybox:latest` (`29.9.3`, compose `5.8.0`, buildx `v0.38.1`), rootless `podman run --rm docker.io/library/busybox:latest` (`6.2.1`, `/run/user/1000/podman/podman.sock`), and `podman-desktop` engine initialization verified |
| Virtualization (`virsh list --all`, `virt-manager` connecting to `qemu:///system`, zero pre-provisioned guests) | `PASS` | `virt-host-validate qemu` passed VMX/KVM/vhost-net/DMAR IOMMU, `virsh -c qemu:///system list --all` shows 0 guests, `virt-manager` `5.1.0` present; user confirmed `virt-manager` acceptance |
| Curated GNOME baseline checks (GDM, Nautilus, GNOME Settings, Weather; no stale NUN units; fallback exclusions applied) | `PASS` | GDM (`51.2`), GNOME Shell (`51.1`), Nautilus (`51.1`, live D-Bus activation + `NautilusPreviewer`), `gnome-control-center 51.1`, `gnome-weather`, all 9 initial excluded packages absent, zero NUN units/binaries verified in booted Gen 9 GNOME; user confirmed GNOME interactive checks and post-acceptance exclusion of `gnome-console`, `gnome-system-monitor`, and `papers` |

---

## 5. Security, Backup & Deferred Milestones

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Firewall (`iptables -S` / `ss -tuln`), `sshd` inactive, Lotus `uinput_proxy` absent in NUN | `PASS` | `firewall.service` active (`nixos-fw` default-drop; podman DNS + mDNS only), `sshd.service` inactive, listening sockets loopback/mDNS/DHCPv6 only, `id uinput_proxy` absent, `/dev/uinput` `0600 root:root` |
| Btrfs `btrbk-home` snapshot creation (`/.snapshots/home.*`) & selective restore | `PASS` | `btrbk-home.timer` active; `systemctl start btrbk-home.service` created readonly `/.snapshots/home.20261207T1057` and selective `cp -a` restore verified byte-identical via `cmp` |
| Restic encrypted off-device backup & restore drill | `BLOCKED` | External backup destination URL/drive and passphrase not yet provisioned |
| Secure Boot (`lanzaboote` + `sbctl` enrollment + Windows BitLocker verification) | `BLOCKED` | `sbctl status` confirmed Secure Boot disabled / not enrolled (`Setup Mode: Disabled`); deferred to separate user-authorized checkpoint (`docs/runbooks/secure-boot.md`) |

---

## 6. Comparable Runtime Measurements (Gen 9 NUN vs Gen 9 GNOME)

| Metric | Gen 9 NUN (`Boot -1`) | Gen 9 GNOME (`Boot 0`) | Notes |
|---|---|---|---|
| Boot time (`systemd-analyze`) | `17.618s` total (`3.989s` userspace) | `17.768s` total (`3.415s` userspace) | `firmware` (`6.08s`/`7.66s`) + `loader` (`3.11s`/`2.99s`) + `kernel` + `initrd` + `userspace` |
| Memory (`free -h`, active desktop) | `5.4Gi` used / `33Gi` avail (`38Gi` total) | `5.7Gi` used / `33Gi` avail (`38Gi` total) | Interactive session snapshots (`ghostty` + terminal/agent workload) |
| ZRAM (`zramctl`) | `19.4G` `zstd` (`4K` data / `0B` swap) | `19.4G` `zstd` (`4K` data / `20K` total / `0B` swap) | Zero swap pressure on both desktops |
| GPU telemetry (`intel_gpu_top`) | Active (`48%`–`55%` RC6, `0.28W`–`0.34W` GPU) | Active (`29%`–`64%` RC6, `0.26W`–`0.62W` GPU) | `i915` Iris Xe (`8086:46a6`) |
| Suspend/resume, 20m battery drain, responsiveness | `User-confirmed PASS` | `User-confirmed PASS` | Confirmed by user prior to §3 finalization |

---

## 7. Revision 3.1 Candidate Validation (Mineral Jade & Kernel `7.3.7`)

### Automated Pre-Activation Verification (Revision 3.1 Candidate)

| Check | Status | Evidence / Target |
|---|---|---|
| Contrast math verification (`MineralJade`, `Glacier`, `AurumSlate` dark/light) | `PASS` | Every normal text & accent pair >= `4.5:1` (`15.08:1` primary text dark, `14.92:1` light) & UI/focus pairs >= `3.0:1` |
| Static assets (`assets/wallpapers/{edp-1,hdmi-a-1}/{01-mineral,02-stillwater,03-monolith}.webp`) | `PASS` | Native `3072x1920` & `3440x1440` lossless WebP; dark top scrim (`top48_max_rgb <= 47`) |
| Formatter & diff hygiene (`nix fmt -- --fail-on-change`, `git diff --check`) | `PASS` | Clean across all tracked Nix files and working tree |
| Static & secret checks (`statix`, `deadnix`, `actionlint`, `gitleaks dir/git`) | `PASS` | Clean across flake tree and Git history |
| Offline config validators (`umbriel config validate -c ... --json`, `noctalia config validate`, `luciole config validate`) | `PASS` | `umbriel`: `valid: true`, `0` diagnostics (`122` keybinds); `noctalia`: `✓ Config is valid` with custom palettes; `luciole`: `Configuration is valid` |
| Flake & evaluation assertions (`nix flake check --no-update-lock-file`) | `PASS` | `169` pure evaluation assertions passed (`NUN`, `GNOME`, `specialisation.gnome`, `lanzabooteEval`, Mineral Jade tokens, greeter config, zero ordering cycle) |
| Candidate A builds (`6.18.66` design-only) | `PASS` | `result-production` `22.0 GiB` (`+13.7 MiB` over Rev 3.0 Gen 10); zero GNOME leakage |
| Candidate B builds (`linuxPackages_latest` -> `7.3.7`) | `PASS` | Fetched `linux-7.3.7`, `linux-7.3.7-modules`, `turbostat-7.3.7` from `cache.nixos.org` (`0` local compiles); `result-nun` (`21.3 GiB`), `result-gnome` (`21.8 GiB`), `result-production` (`22.0 GiB`, `+7.2 MiB` over Candidate A) built cleanly; both NUN & GNOME resolve `kernel -> linux-7.3.7/bzImage` |

### Booted Generation 11 Runtime Validation (`Linux 7.3.7` NUN, `33887c0`)

| Check | Status | Evidence / Observed Result |
|---|---|---|
| Booted revision, kernel & boot latency | `PASS` | Generation 11 (`33887c0`, Linux `7.3.7`), `systemd-analyze` `15.916s` (`1.040s` kernel, `4.147s` userspace), zero failed system/user units (`systemctl --failed`, `systemctl --user --failed`) |
| `noctalia-greeter 1.7.1`, `umbriel.service` & `noctalia.service` | `PASS` | Clean `noctalia-greeter` login (`minhqng`, `Umbriel`, `eDP-1` `1.5x`, `207.3 ms` first frame, zero errors); `umbriel.service` (`~106.6 MiB` RSS) + `noctalia.service` (`~211.7 MiB` RSS) + `umbriel-session.target` active with zero cycles |
| Noctalia mutable state & Luciole Mineral Jade sync | `PASS` | `~/.local/state/noctalia/settings.toml` remained clean (`20` bytes, `config_version = 20`); `noctalia config export` kept `lockscreen_widgets.enabled = true`, `thickness = 34`, `capsule_thickness = 0.86`, `dock.enabled = false`, `Ho Chi Minh City, Vietnam`, and `MineralJade`; `~/.config/luciole/colors.toml` synced cleanly |
| Intel Iris Xe (`i915`), Mesa/Vulkan/VA-API & `eDP-1` (`1.5x`) | `PASS` | `0000:00:02.0` (`8086:46a6`) bound to `i915`, `glxinfo -B` (`Mesa 26.3.1`, `Accelerated: yes`), `vulkaninfo` (`1.4.363`), `vainfo` (`Intel iHD 26.3.5`), `intel_gpu_top` (`51%`–`65%` RC6, `0.22W`–`0.37W`), `eDP-1` `3072x1920@60.001` at `1.5x` (`2048x1241+0+39` usable) |
| Keyring, Polkit, Fcitx5 Lotus & XDG Portals | `PASS` | `gkr-pam` unlocked `org.freedesktop.secrets` (`secret-tool` ok), `gcr-ssh-agent` ED25519 key loaded, Noctalia Polkit agent registered at `/org/noctalia/PolkitAuthenticationAgent`, `fcitx5` (`wayland_v2`, `fcitx5-remote -s lotus` ok, zero `uinput_proxy`), portals (`ScreenCast` v4, `Screenshot` v2, `FileChooser` v4, `Secret` v1, `Settings` v2) |
| Networking, audio, webcam, power, WebHID, containers, KVM & backup | `PASS` | `wlp0s20f3` (`ANHNT5G`), BT `AutoEnable=false` (`Powered: no`), PipeWire/WirePlumber SOF audio, `/dev/video0..1` webcam, `powerprofilesctl` (`* balanced`), `/dev/hidraw0` active-seat `uaccess` ACL, `/dev/kvm`, `docker run` + rootless `podman run` (`busybox:latest`), `virsh`, `nixos-fw`, `btrbk-home` dryrun/timer, `efibootmgr` + Gen 10 `6.18.66` retained |
| Runtime defects caught on Gen 11 & patched for Gen 12 | `PASS` (verified Gen 12) | `adjustments-horizontal` bar icon rendered cleanly with zero `[WRN] [glyph]` logs and `org.gnome.Weather` launched cleanly via `gapplication` (`glib.bin`) |

### Booted Generation 12 Runtime Validation (`Linux 7.3.7` NUN, `3a08ad2`)

| Check | Status | Evidence / Observed Result |
|---|---|---|
| Booted revision, kernel & boot latency | `PASS` | Generation 12 (`3a08ad2`, Linux `7.3.7`), `systemd-analyze` `15.722s` (`1.054s` kernel, `3.999s` userspace), zero failed system/user units (`systemctl --failed`, `systemctl --user --failed`) |
| `noctalia-greeter 1.7.1`, `umbriel.service`, `noctalia.service` & `luciole` | `PASS` | Clean `noctalia-greeter` login (`210.7ms` scene draw); `umbriel.service` (`~102.7 MiB` RSS) + `noctalia.service` (`~177.6 MiB` RSS) + `umbriel-session.target` active with zero warnings/errors at boot; `luciole` (`dev.noctalia.luciole`) verified in live screenshot with Mineral Jade palette |
| Gen 12 fixes: `adjustments-horizontal` glyph & `org.gnome.Weather` dispatch | `PASS` | Live screenshot verified crisp `adjustments-horizontal` control-center capsule icon with zero `[WRN] [glyph]` entries; `systemd-run --user --collect -- gapplication launch org.gnome.Weather` opened `org.gnome.Weather` cleanly (`gapplication` in `PATH`) |
| Intel Iris Xe (`i915`), Mesa/Vulkan/VA-API, keyring, Polkit, Fcitx5, portals, containers, KVM & backup | `PASS` | Re-verified on Gen 12 (`0000:00:02.0` -> `i915`, `glxinfo -B` Mesa `26.3.1`, `vulkaninfo` `1.4.363`, `vainfo` `26.3.5`, `intel_gpu_top` `75.4%` RC6 / `0.008W` GPU, `eDP-1` `1.5x`, `s2idle`, `secret-tool` ok, `gcr-ssh-agent` ED25519 ok, `/org/noctalia/PolkitAuthenticationAgent`, `fcitx5-remote -s lotus` ok, portals `ScreenCast` v4 / `Screenshot` v2 / `FileChooser` v4 / `Secret` v1 / `Settings` v2, `docker run` + rootless `podman run`, `/dev/kvm`, `virsh`, `nixos-fw`, `btrbk-home` dryrun/timer, `/dev/hidraw0` `uaccess`, `efibootmgr`, Gen 10 `6.18.66` retained) |
| Live visual inspection of bar, Launcher, Clipboard, Overview, Cheatsheet, OSD, Settings, Session & Luciole | `PASS` | Live screenshots inspected across empty desktop, tiled Ghostty, `34 px` / `0.86` bar, Launcher, Clipboard, Overview, Cheatsheet (`122` keybinds), Brightness OSD (`80%`), Settings, Session menu, and Luciole |
| Visual defect caught on Gen 12 & patched for Gen 13 | `PASS` (verified Gen 13) | Floating `control_center_placement` & `wallpaper_placement` verified in Gen 13 screenshots over Ghostty with frosted Mineral Jade backdrops, `1 px` borders, and compositor blur |

### Booted Generation 13 Runtime Validation (`Linux 7.3.7` NUN, `658133d`)

| Check | Status | Evidence / Observed Result |
|---|---|---|
| Booted revision, kernel, boot latency & Gen 10 delta | `PASS` | Generation 13 (`658133d`, `/nix/store/mrlhqk745aiivbhh4189bvkq5ll504q1-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305`, `Linux 7.3.7`), `systemd-analyze` `15.978s` (`1.048s` kernel, `4.265s` userspace), zero failed system units (`systemctl --failed`); `nvd diff` vs Gen 10 (`6.18.66`): `2146 -> 2151` paths (`+20.9 MiB`), `/boot` `117M` / `3.9G` |
| Gen 13 fix: Floating Control Center (`Home`/`System`/`Notifications`) & Wallpaper picker | `PASS` | Live screenshots over tiled Ghostty confirmed frosted Mineral Jade outer panel backdrops, `1 px` `outline_variant` borders, rounded corners, and compositor blur without text bleed-through |
| `MineralJade` Light/Dark mode toggle & Luciole live color sync | `PASS` | `noctalia msg theme-mode-toggle` switched cleanly to Light mode (`#1e5c4e` / `#f2f7f5` synced to `~/.config/luciole/colors.toml`, verified via Control Center screenshot) and restored Dark mode (`#91c8b9` / `#101719`) |
| `org.gnome.Weather` launcher dispatch, terminal scratchpad & scrolling extents | `PASS` | Boot user journal confirmed live `gapplication launch org.gnome.Weather` session (`direct scanout on`); `umbriel msg scratchpad-toggle terminal` opened centered `72% x 68%` floating Ghostty scratchpad (`1475x844+286+237`); `window-cycle-primary-extent` cycled `1004 -> 1343 -> 665 -> 1004` px cleanly |
| Hardware, security, input, portals, containers & backup re-check | `PASS` | `00:02.0` -> `i915`, Mesa `26.3.1` (`4.6` / Vulkan `1.4.363`), Intel iHD `26.3.5`, `eDP-1` `3072x1920@60.001` (`1.5x`), `wlp0s20f3` (`ANHNT5G`), BT adapter toggle (`noctalia msg bluetooth-enable`/`disable`) ok, PipeWire/WirePlumber SOF audio, `/dev/video0..1`, `powerprofilesctl` `* balanced`, `[s2idle]`, `secret-tool` ok, `gcr-ssh-agent` ED25519 ok, `/org/noctalia/PolkitAuthenticationAgent`, `fcitx5-remote -s lotus` ok (`uinput_proxy` absent, `/dev/uinput` `0600 root:root`), `/dev/hidraw0` `uaccess`, `docker run` + rootless `podman run`, `/dev/kvm`, `virsh`, `firewall.service`, `btrbk-home.timer`, and `efibootmgr` (`Boot0004*`/`Boot0001*`) verified |

### Booted Generation 15 Runtime Validation (`Linux 7.3.7` NUN, `70aff5c`)

| Check | Status | Evidence / Observed Result |
|---|---|---|
| Booted revision, kernel & boot latency | `PASS` | Generation 15 (`70aff5c`, `/nix/store/ckza279d6f7h98w6niag01kx58mlk26s-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305`, `Linux 7.3.7`), `systemd-analyze` `14.787s` (`1.039s` kernel, `2.775s` userspace), zero failed system units (`systemctl --failed`) |
| `HDMI-A-1` `3440x1440@99.982` + `eDP-1` `1.5x` dual-monitor layout | `PASS` | `umbriel outputs` verified `eDP-1` (`3072x1920@60.001 Hz`, `1.5x`, `2048x1241+0+39` usable) and `HDMI-A-1` (`ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353`, `3440x1440@99.982 Hz`, `1.0x`, `[2048,0]`, `3440x1401+2048+39` usable) |
| Rolling `Linux 7.3.7` `s2idle` suspend/resume & Bluetooth peripheral | `PASS` | `s2idle` suspend/resume verified (`journalctl -b -2`: `PM: suspend entry (s2idle)` `17:28:14` -> `PM: suspend exit` `19:32:39`); Bluetooth `Akko BT5.1` (`D9:38:CE:0B:5A:EA`) `Paired: yes`, `Connected: yes` on `7.3.7` |
| Keyring, graphics, audio, containers, KVM & WebHID on Gen 15 | `PASS` | `gkr-pam` unlocked `gnome-keyring-daemon` (`secret-tool` round-trip `ok`), `i915` + Mesa `26.3.1` + Vulkan `1.4.363` + Intel iHD `26.3.5`, PipeWire/WirePlumber active, `/dev/hidraw0` active-seat `uaccess`, `virsh` `0` guests, `docker.socket`, `btrbk-home.timer`, `gcr-ssh-agent.socket`, `fcitx5` active (`1`) |
| Isolated anonymous HTTPS recovery drill (`nix-config-state`) | `PASS` | Clean temp `$HOME` with `GIT_SSH_COMMAND=false`, `SSH_AUTH_SOCK=""`, and absent `NIX_CONFIG_REPO`: `reconcile-login` restored `state/inspiron-7620` via `https://github.com/minhqng/nix-config.git` and configured `pushurl = git@github.com:minhqng/nix-config.git` |
| Automatic Desktop State Sync (GUI capture, sanitize, commit, push) | `PASS` (defect fixed for Gen 16) | Automatic GUI edits in Noctalia Settings committed & pushed `bbc0000`, `62835a7`, `ae5a99b`, `cb6554a`, `b02f973` to `origin/state/inspiron-7620` without manual commands while preserving `[location] auto_locate = true` and scrubbing `lockscreen.fingerprint` & `shell.greeter_sync`; **defect caught**: 5 writes in 5s (`23:34:56`–`23:35:01`) tripped `noctalia-state-debounce.service` `start-limit-hit` (`unit-start-limit-hit` on `noctalia-state-watch.path`) — fixed with `StartLimitIntervalSec = 0` for Generation 16 |

### Booted Generation 16 Runtime & `NUN -> GNOME -> NUN` Validation (`Linux 7.3.7`, `33916f2`)

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Gen 16 NUN burst-write debounce & zero failed units | `PASS` | `StartLimitIntervalUSec=0` confirmed on `noctalia-state-debounce.service`; `8` consecutive rapid triggers exited `0` (`{"action": "unchanged"}`) on both `Boot -2` and `Boot 0`, `noctalia-state-watch.path` remained `active (waiting)`, and `systemctl --failed` / `systemctl --user --failed` stayed empty |
| `specialisation.gnome` (`Linux 7.3.7`, `Boot -1`) & `NUN -> GNOME -> NUN` continuity | `PASS` | Booted Gen 16 `NixOS (gnome)` (`Boot -1`, `/nix/store/j9mg8qim970y1nqgc9rcx21rp8f68wav-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305`, `Linux 7.3.7`, `systemd-analyze` `14.780s`), verified GDM + `gnome-shell` (`mutter 51.1`, `i915`, `wayland-0`) + `fcitx5-lotus-server@minhqng.service` (`uinput_proxy`, `fcitx5 5.1.23`) + zero NUN leakage, shut down cleanly (`00:04:24`), and returned automatically to default Gen 16 NUN (`Boot 0`, `/nix/store/slzffss3ncqj92asmy1jc3a6wisdhpkv-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305`, `15.507s`) |
| Post-GNOME Gen 16 NUN runtime, hardware, containers & state preservation (`Boot 0`) | `PASS` | Verified `eDP-1` (`3072x1920@60.001 Hz`, `1.5x`) + `HDMI-A-1` (`VG34VQL3A`, `3440x1440@99.982 Hz`, `1.0x`), `i915` (Mesa `26.3.1` / Vulkan `1.4.363` / iHD `26.3.5`), PipeWire `1.6.11`, `/dev/video0..1`, `Akko BT5.1` (`AutoEnable=false`), `secret-tool` (`gkr-pam` via `greetd`), `gcr-ssh-agent` ED25519, `/org/noctalia/PolkitAuthenticationAgent`, `fcitx5-remote -s lotus` (`uinput_proxy` absent, `/dev/uinput` `0600 root:root`), `/dev/hidraw0` `uaccess`, `docker` + rootless `podman` (`busybox:latest`), `/dev/kvm` + `virsh`, `firewall.service`, `btrbk` dryrun/timer, `state/inspiron-7620` (`2920e7f`, `0` `gitleaks` hits across `44` commits), `10/10` `test_state_sync.py`, and Generations `7`–`16` (`Gen 10` `6.18.66` + Windows `Boot0001*`) intact |
| Interactive visual & desktop workflow sign-off (`NUN -> GNOME -> NUN`) | `PASS` | User completed the `Boot -2` (Gen 16 NUN) -> `Boot -1` (Gen 16 GNOME) -> `Boot 0` (Gen 16 NUN: `ghostty`, `control-center`, `code`, `firefox`, `launcher`) interactive cycle, confirmed live configs (`noctalia config validate`, `luciole config validate ~/.config/luciole/config.toml`, `umbriel config validate`), and authorized final release completion |

---

## 8. Mineral Jade — Atelier Terminal Experience (`Ghostty` & `Fastfetch`)

### Pre-Activation Evaluation, Contrast, Config & Isolated Runtime Checks

| Check | Status | Evidence / Scope |
|---|---|---|
| Flake eval, formatting & lint (`nix fmt`, `statix`, `deadnix`, `umbriel-config`, `tests/evaluation.nix`) | `PASS` | `185` pure evaluation assertions passed (`NUN`, `GNOME`, `specialisation.gnome`, `lanzabooteEval`); covers shared Ghostty/Fastfetch checks, 6 generated themes (16 ANSI indices each), single package ownership, NUN `0.92`+blur vs GNOME `0.96`+no-blur isolation, preserved `com.mitchellh.ghostty.scratchpad`, and `builtin_ids = [ "luciole" ]` |
| Candidate system builds (`result-nun`, `result-gnome`, `result-production`) | `PASS` | Built cleanly with `--no-update-lock-file` (`flake.lock` untouched) |
| Ghostty config validation (`ghostty +validate-config`) | `PASS` | Validated generated NUN (`0.92`, `background-blur = true`) and GNOME (`0.96`, `background-blur = false`) configs cleanly with zero warnings or duplicate keys |
| Contrast audit (6 palettes × nominal / `0.92` / `0.96`) | `PASS` | Computed directly on generated theme files: dark `fg/bg` `15.08–15.16:1` nominal (`14.68–14.76:1` over `#284043` wallpaper, `12.16–12.25:1` over `#FFFFFF`); `mineral-jade-light` `14.92:1` nominal, `13.63:1` (`p1 4.75:1`) at GNOME `0.96` over `#000000` |
| Font & glyph audit (`JetBrainsMonoNerdFontMono-Regular.ttf`) | `PASS` | `upem=1000`, `1.320em` cell height; pure native `cmap` coverage confirmed for Block Elements, `◆`, `◈`, ●, and Vietnamese `ế ồ ữ đ` (diagonal triangles avoided due to fallback) |
| Live `wayland-0` isolated Ghostty & Umbriel protocol check | `PASS` | Tested on active NUN `eDP-1` (`3072x1920 @ 1.50x`) under isolated `XDG_CONFIG_HOME` + `--gtk-single-instance=false`: `WAYLAND_DEBUG=1` verified `ext_background_effect_surface_v1.set_blur_region` (non-empty) and `org_kde_kwin_server_decoration` `mode(2)`; `[tile 1004x1215]` (`61×111`), `[float 1475x844+286+237] [scratchpad=terminal]`, all 6 themes, `tmux 3.8`, `bat`, `delta`, `fzf`, `lazygit`, OSC 8, Unicode, and GNOME-mode config startup succeeded; `ff` & `fffull` inside Ghostty confirmed `Terminal: ghostty 1.4.0` and `Term Font: JetBrainsMono Nerd Font Mono · 11pt` |
| Fastfetch responsive PTY width matrix (`ff` / `fffull`) | `PASS` | PTY harness (`NO_COLOR` unset, `COLUMNS` unset, `stty size` via fd 3): `108`/`90` -> `Signature` (`89` cols max), `89`/`68` -> `Compact` (`65` cols max), `67`/`52` -> `Narrow` (`46` cols max), `NO_COLOR=1`/`TERM=dumb`/pipe -> `Plain` (`58` cols max); `fffull` cleanly aligned `Swap` and `Wi-Fi` (`<= 111` cols with logo) |
| Performance benchmarks (`hyperfine --warmup 5 --runs 30`) | `PASS` | `bash -i` (no welcome): `29.9ms` med / `32.1ms` p95; `Signature`: `184.8ms` / `209.0ms`; `Compact`: `81.4ms` / `99.1ms`; `Narrow`: `79.2ms` / `94.0ms`; `Plain`: `178.4ms` / `191.3ms`; `Full`: `221.6ms` / `233.1ms` (vs upstream `baseline-default` `175.3ms` / `206.7ms`) |

### Activated Generation 17 NUN Runtime Validation (`0427887`, `Linux 7.3.7`)

| Check | Status | Procedure / Observed Evidence |
|---|---|---|
| Production activation & zero failed units | `PASS` | Activated `.#inspiron-7620` (`nixos-rebuild switch --no-update-lock-file`) to Generation 17 (`/nix/store/mqgazswga57fkhcrqn4zpy6nf7g58r2s-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305`); `home-manager-minhqng.service` restarted cleanly, `umbriel.service` / `noctalia.service` / `umbriel-session.target` active, zero failed system or user units (`systemctl --failed`, `systemctl --user --failed`), `umbriel config validate --json` `valid: true` |
| Deployed Ghostty & Fastfetch configs & Bash integration | `PASS` | Verified live symlinks under `~/.config/ghostty/{config,themes/*}` and `~/.config/fastfetch/{config.jsonc,profiles/*,logos/*}`, `ghostty +validate-config`, `ghostty +show-config` (`0.92`, `background-blur = true`, `ctrl+alt+{h,j,k,l}`), `~/.bashrc` sourcing `ghostty.bash` alongside `starship_precmd`, and live `ff` / `fffull` inside interactive Ghostty reporting `Booted 16 · Active 17`, `Terminal: ghostty 1.4.0`, and `Term Font: JetBrainsMono Nerd Font Mono · 11pt` |
| Live scratchpad & Noctalia Light/Dark switching | `PASS` | Verified `--class=com.mitchellh.ghostty.scratchpad` opens `[float 1475x844+286+237] [scratchpad=terminal]`; toggled `noctalia msg theme-mode-toggle` (`org.freedesktop.appearance color-scheme` `uint32 1` -> `uint32 2` -> `uint32 1`) while `~/.config/ghostty/config` symlink remained immutable and `state/inspiron-7620` worktree remained clean |
| Bootloader & generation preservation (`/boot`) | `PASS` | Confirmed `/boot/loader/entries/` retains Generation 17 NUN default (`Linux 7.3.7`), Generation 17 `NixOS (gnome)`, Generation 10 (`Linux 6.18.66`), and `efibootmgr` preserves `Boot0004*` (`systemd-bootx64.efi`) + `Boot0001*` Windows Boot Manager (`3.9 GiB` free on `/boot`) |

### Remaining Reboot & Unconnected Hardware Checklist

- [ ] Reboot into `NixOS (gnome)` (Generation 17 `specialisation.gnome`) via bootloader menu to verify live GNOME `0.96` Light/Dark readability, native headerbars, and `Ctrl+Alt+H/J/K/L` split navigation without live display-manager replacement.
- [ ] Attach external `HDMI-A-1` (`3440x1440 @ 100 Hz`, scale `1.0`) when connected to confirm physical `11 pt` rendering, tiling extents (`0.333`/`0.5`/`0.667`), and `ff` / `fffull` visual ergonomics (`eDP-1` was the only attached output during this validation pass).
