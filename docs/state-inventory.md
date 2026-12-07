# Machine & State Inventory (`inspiron-7620`)

Observed pre-activation Revision 3.0 live runtime baseline (`Gen 10`) and Revision 3.1 candidate build measurements on `2026-12-07`.

## 1. Host & Booted Baseline

- **Host**: `inspiron-7620` (Dell Inspiron 16 Plus 7620), `x86_64-linux`
- **CPU**: Intel Core i7-12700H (14 cores: 6 P-cores + 8 E-cores, 20 threads)
- **RAM / Swap**: `38Gi` physical memory reported by `free` (`5.5Gi` used / `33Gi` avail in live NUN session); `19Gi` `zram0` (`zstd`, `0B` swap used)
- **GPU**: Intel Iris Xe (`8086:46a6`), PCI device `0000:00:02.0` bound driver `i915` via `lspci -nnk` and `/sys/class/drm/card1/device/driver` (`xe` module is also present/loaded without PCI driver binding)
- **Wireless / Bluetooth**: Intel AX211 (`8086:51f0` `iwlwifi`, `8087:0033` USB BT)
- **Audio**: `sof-audio-pci-intel-tgl`
- **Fingerprint Reader**: Goodix `27c6:639c` (unsupported in pinned `libfprint-1.94.100`)
- **Displays (verified live EDID & `umbriel outputs`)**: Internal `eDP-1` (`BOE 0x09d5`, `3072x1920@60.001` at `1.5x` -> `2048x1280` logical `[0, 0]`); External `HDMI-A-1` (`ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353`, `3440x1440`, advertised EDID modes `59.973`, `74.983`, `99.982` Hz, `1.0x` `[2048, 0]`)
- **Active OS**: NixOS `27.05.20261201.c555305 (Axolotl)`, `nix (Nix) 2.35.6`, Linux `6.18.66` (`umbriel 0.1.0`, `noctalia 5.6.0`, `fcitx5 5.1.23`)
- **Booted & Current System**: `/nix/store/ryjvr66g48q0s7p03amr7568xnw5q63j-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` (Generation 10, `workstation-rev3.0` at `e747da2`)
- **Boot Time Baseline**: `17.741s` total (`3.165s` userspace via `systemd-analyze`; `noctalia` RSS `196620 KiB`, `umbriel` RSS `118072 KiB`)
- **Retained System Generations**: Prior known-good generations retained in `/nix/var/nix/profiles/system` with `configurationLimit = 10` in `systemd-boot` (keeping Generation 10 directly selectable alongside newer generations)
- **UEFI / Secure Boot / TPM**: UEFI 2.70 (Dell 1.00), `systemd-boot 262.2`, `Secure Boot: disabled (unknown)`, `TPM2 Support: yes`

## 2. Partition & Btrfs Layout

| Device | Filesystem | Label | UUID / Size | Role |
|---|---|---|---|---|
| `/dev/nvme0n1p1`–`p4` | FAT32 / Microsoft / NTFS | `WIN_OS`, Recovery | Dual-boot Windows 11 | Untouched secondary OS |
| `/dev/nvme0n1p5` | FAT32 (`vfat`) | `NIXOSBOOT` | `E10C-B420`, `4.0 GiB` | Linux ESP mounted at `/boot` (`102M` used / `3.9G` avail, 3%) |
| `/dev/nvme0n1p6` | Btrfs | `nixos` | `ed9c04ef-5f2b-42cf-988c-c05eb50dfd20`, `726.00 GiB` | Linux root subvolid 5 (`/`), `23G` used / `703G` avail (4%) |

## 3. Identity & Preserved User State

- **User**: `minhqng`, `UID=1000`, primary `GID=100` (`users`)
- **Baseline groups**: `users`, `wheel`, `networkmanager`, `docker`, `libvirtd` (`input` deliberately omitted)
- **Subordinate IDs (`/etc/subuid`, `/etc/subgid`)**: `minhqng:100000:65536`
- **Preserved persistent paths**: `~/.config/antigravity`, `~/.local/bin/agy`, `~/.config/Code/User/` (merged mutable settings), `~/.vscode/argv.json`, `~/.config/mimeapps.list` (`firefox.desktop`), Firefox & Brave profiles, `~/.config/fcitx5/profile`, `~/.local/share/fonts/private/`.
- **Mutable desktop state**: `~/.local/state/noctalia/` (`drwx------`) reconciled cleanly post-backup (`~/.local/state/noctalia.bak-rev3.0-*`) by removing only the stale `[lockscreen_widgets]` subtree from `settings.toml` while preserving `config_version = 20`, `state.toml`, notification/clipboard encrypted stores, and usage history.
- **Home Manager**: Integrated via NixOS (`home-manager-minhqng.service`), managing `~/.bashrc`, `~/.bash_profile`, `~/.profile`, `~/.config/git/config`, `~/.config/ghostty/config`, `~/.config/starship.toml`, `~/.config/noctalia/config.toml`, `~/.config/noctalia/palettes/{MineralJade,Glacier,AurumSlate}.json`, `~/.config/umbriel/config.toml`, `~/.config/luciole/config.toml`, `~/.config/environment.d/10-home-manager.conf`, and (on NUN) `noctalia-state-*` user systemd units storing isolated snapshot state in `~/.local/state/nix-config-state/`.
- **Bootloader Retention**: Updated in `modules/nixos/boot.nix` to `configurationLimit = 10` for Revision 3.1 desktop-sync builds so Generation 10 stays directly selectable alongside newer generations (`4.0 GiB` ESP).

## 4. Measured Revision 3.1 Candidate Closures & Physical Storage

| Target | Closure Size (NAR) | Notes |
|---|---:|---|
| Active baseline (Gen 10, `6.18.66`) | `~22.0 GiB` | `/nix/store/ryjvr66g48q0s7p03amr7568xnw5q63j-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` |
| Candidate A (`6.18.66`, commit `5e25645`) | `22.0 GiB` | `+13.7 MiB` vs Gen 10 (assets + Mineral Jade configs only) |
| Candidate B `result-nun` (`linuxPackages_latest` `7.3.7`) | `21.3 GiB` | Independent NUN target |
| Candidate B `result-gnome` (`linuxPackages_latest` `7.3.7`) | `21.8 GiB` | Independent GNOME target |
| Candidate B `result-production` (`linuxPackages_latest` `7.3.7`) | `22.0 GiB` | Parent NUN + non-inherited GNOME specialisation (`kernel -> 7.3.7`) |

- **Physical storage after Rev 3.1 Candidate A & B builds**: `/` `23G` used / `703G` free (4% of `726 GiB`); `/boot` `102M` used / `3.9G` free (3% of `4.0 GiB`).

## 5. Observed Booted Generation 11 Runtime (`Linux 7.3.7` NUN)

- **Booted System**: `/nix/store/7ric54sv4jyzxhzsn8s8cjpz25gfm8nw-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` (Generation 11, revision `33887c0`, Linux `7.3.7`)
- **Boot Time**: `15.916s` total (`5.821s` firmware + `3.123s` loader + `1.040s` kernel + `1.783s` initrd + `4.147s` userspace via `systemd-analyze`)
- **Session Memory**: `2.0Gi`–`2.1Gi` used / `36Gi` avail (`38Gi` total), `zram0` `19.4G` `zstd` (`0B` swap used); `noctalia` RSS `~211.7 MiB`, `umbriel` RSS `~106.6 MiB`
- **GPU & Media**: PCI `0000:00:02.0` (`8086:46a6`) bound to `i915` (`xe` module loaded without PCI binding); Mesa `26.3.1` (`4.6 Core`), Vulkan `1.4.363`, Intel iHD VA-API `26.3.5`, `intel_gpu_top` active (`51%`–`65%` RC6, `0.22W`–`0.37W` GPU)
- **Live Display & Sleep**: `eDP-1` (`BOE 0x09d5`, `3072x1920@60.001 Hz`, `1.5x` scale, `2048x1241+0+39` usable area); `HDMI-A-1` disconnected at validation time; `s2idle` active in `/sys/power/mem_sleep`
- **Mutable State Post-Reboot**: `~/.local/state/noctalia/settings.toml` stayed clean (`20` bytes, `config_version = 20`); `noctalia config export` kept `lockscreen_widgets.enabled = true` and `MineralJade`; `~/.config/luciole/colors.toml` regenerated cleanly with Mineral Jade dark/light tokens

## 6. Observed Booted Generation 13 Runtime (`Linux 7.3.7` NUN)

- **Booted System**: `/nix/store/mrlhqk745aiivbhh4189bvkq5ll504q1-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` (Generation 13, revision `658133d`, Linux `7.3.7`)
- **Gen 10 -> Gen 13 Closure Delta (`nvd diff`)**: `2146 -> 2151` paths (`+20.9 MiB` disk usage: `linux`/`initrd`/`turbostat` `6.18.66 -> 7.3.7`, `glib.bin`, Mineral Jade palettes, `luciole-config.toml`, and `wallpapers`); `/boot` `117M` used / `3.9G` free (`3%`)
- **Boot Time & Session Memory**: `15.978s` total (`5.746s` firmware + `3.121s` loader + `1.048s` kernel + `1.797s` initrd + `4.265s` userspace via `systemd-analyze`); `2.1Gi` used / `36Gi` avail (`38Gi` total), `zram0` `19.4G` `zstd` (`4K` data / `0B` swap used)
- **GPU & Media**: PCI `0000:00:02.0` (`8086:46a6`) bound to `i915`; Mesa `26.3.1` (`4.6`), Vulkan `1.4.363`, Intel iHD VA-API `26.3.5`
- **Mutable State Post-Reboot**: `~/.local/state/noctalia/settings.toml` carries `config_version = 20` and user-toggled `[location] auto_locate = true`; `noctalia config export` keeps `control_center_placement = "floating"`, `wallpaper_placement = "floating"`, `thickness = 34`, `capsule_thickness = 0.86`, `MineralJade` (`mode = "dark"`), and `~/.config/luciole/colors.toml` tracks dark/light mode toggles live

## 7. Observed Booted Generation 16 Runtime & Continuity (`Linux 7.3.7` NUN <-> GNOME)

- **Booted & Active System (Gen 16 NUN, `33916f2`)**: `/nix/store/slzffss3ncqj92asmy1jc3a6wisdhpkv-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` (NixOS `27.05.20261201.c555305`, Linux `7.3.7`)
- **Gen 16 `specialisation.gnome` (`Boot -1`)**: `/nix/store/j9mg8qim970y1nqgc9rcx21rp8f68wav-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305` (`Linux 7.3.7`); `systemd-analyze` `14.780s` (`1.045s` kernel, `3.048s` userspace), GDM + `gnome-shell` (`mutter 51.1`, `i915`, `wayland-0`) + `fcitx5-lotus-server@minhqng.service` (`uinput_proxy`), clean shutdown (`00:04:24`) returning to default Gen 16 NUN (`Boot 0`)
- **Gen 10 -> Gen 16 Closure Delta (`nvd diff`)**: `2146 -> 2163` paths (`+37.3 MiB` disk usage including `linux`/`initrd`/`turbostat` `7.3.7`, `nix-config-state` + `gitleaks`, `noctalia-state-*` units, Mineral Jade palettes, and `wallpapers`); `/` `24G` used / `700G` avail (`4%` of `726G`), `/boot` `161M` used / `3.9G` avail (`4%` of `4.0G`), Generations `7`–`16` listed in `bootctl list` (`Gen 10` `6.18.66` and `Boot0001* Windows Boot Manager` retained)
- **Boot Time & Session Memory (Gen 16 NUN)**: `15.411s` (`Boot -2`) and `15.507s` (`Boot 0`: `6.068s` firmware + `3.147s` loader + `1.046s` kernel + `1.745s` initrd + `3.498s` userspace via `systemd-analyze`); `2.8Gi` used / `36Gi` avail (`38Gi` total), `zram0` `19.4G` `zstd` (`4K` data / `0B` swap used)
- **Dual-Monitor Display & GPU (`Boot 0`)**: `eDP-1` (`BOE 0x09d5`, `3072x1920@60.001 Hz`, `1.5x`, `2048x1241+0+39` usable) and `HDMI-A-1` (`ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353`, `3440x1440@99.982 Hz`, `1.0x`, `[2048, 0]`, `3440x1401+2048+39` usable); PCI `00:02.0` (`8086:46a6`) bound to `i915`, Mesa `26.3.1` (`4.6` / Vulkan `1.4.363`), Intel iHD `26.3.5`, `intel_gpu_top` (`63.1%` RC6)
- **Desktop State Sync (`state/inspiron-7620`)**: Synchronized cleanly at `2920e7f` (`Uncaptured edits: no`, `Pending push: no`, `0` `gitleaks` hits across `44` state commits); `StartLimitIntervalUSec=0` active on `noctalia-state-debounce.service` and `~/.local/state/noctalia/settings.toml` + `~/.config/luciole/colors.toml` preserved cleanly across the `NUN -> GNOME -> NUN` reboot round-trip
