# Machine & State Inventory (`inspiron-7620`)

Observed pre-activation Revision 3.0 live runtime baseline (`Gen 10`) and Revision 3.1 candidate build measurements on `2026-12-07`.

## 1. Host & Booted Baseline

- **Host**: `inspiron-7620` (Dell Inspiron 16 Plus 7620), `x86_64-linux`
- **CPU**: Intel Core i7-12700H (14 cores: 6 P-cores + 8 E-cores, 20 threads)
- **RAM / Swap**: `38Gi` physical memory reported by `free` (`5.5Gi` used / `33Gi` avail in live NUN session); `19Gi` `zram0` (`zstd`, `0B` swap used)
- **GPU**: Intel Iris Xe (`8086:46a6`, active `xe` DRM module observed in `lsmod`)
- **Wireless / Bluetooth**: Intel AX211 (`8086:51f0` `iwlwifi`, `8087:0033` USB BT)
- **Audio**: `sof-audio-pci-intel-tgl`
- **Fingerprint Reader**: Goodix `27c6:639c` (unsupported in pinned `libfprint-1.94.100`)
- **Displays (verified live EDID & `umbriel outputs`)**: Internal `eDP-1` (`BOE 0x09d5`, `3072x1920@60.001` at `1.5x` -> `2048x1280` logical `[0, 0]`); External `HDMI-A-1` (`ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353`, `3440x1440`, advertised EDID modes `59.973`, `74.983`, `99.982` Hz, `1.0x` `[2048, 0]`)
- **Active OS**: NixOS `27.05.20261201.c555305 (Axolotl)`, `nix (Nix) 2.35.6`, Linux `6.18.66` (`umbriel 0.1.0`, `noctalia 5.6.0`, `fcitx5 5.1.23`)
- **Booted & Current System**: `/nix/store/ryjvr66g48q0s7p03amr7568xnw5q63j-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` (Generation 10, `workstation-rev3.0` at `e747da2`)
- **Boot Time Baseline**: `17.741s` total (`3.165s` userspace via `systemd-analyze`; `noctalia` RSS `196620 KiB`, `umbriel` RSS `118072 KiB`)
- **Retained System Generations**: Prior known-good generations retained in `/nix/var/nix/profiles/system` with `configurationLimit = 5` in `systemd-boot`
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
- **Mutable desktop state observation**: `~/.local/state/noctalia/settings.toml` (`config_version = 20`) currently records `[lockscreen_widgets] enabled = false`, which takes precedence over declarative `~/.config/noctalia/config.toml`. Back up `~/.local/state/noctalia` and remove that stale override once authorized during Rev 3.1 handover so declarative Mineral Jade lockscreen widgets activate cleanly.
- **Home Manager**: Integrated via NixOS (`home-manager-minhqng.service`), managing `~/.bashrc`, `~/.bash_profile`, `~/.profile`, `~/.config/git/config`, `~/.config/ghostty/config`, `~/.config/starship.toml`, `~/.config/noctalia/config.toml`, `~/.config/noctalia/palettes/{MineralJade,Glacier,AurumSlate}.json`, `~/.config/umbriel/config.toml`, `~/.config/luciole/config.toml`, and `~/.config/environment.d/10-home-manager.conf`.

## 4. Measured Revision 3.1 Candidate Closures & Physical Storage

| Target | Store Path | Closure Size (NAR) | Notes |
|---|---|---:|---|
| Active baseline (Gen 10, `6.18.66`) | `/nix/store/ryjvr66g48q0s7p03amr7568xnw5q63j-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `~22.0 GiB` | Booted Rev 3.0 NUN generation |
| Candidate A `result-production` (design only, `6.18.66`) | `/nix/store/qzf3h8f7krkzl2xs5ynpn95f82q0nggv-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `22.0 GiB` | `+13.7 MiB` vs Gen 10 (assets + Mineral Jade configs only) |
| Candidate B `result-nun` (`linuxPackages_latest` `7.3.7`) | `/nix/store/q1zwr4bkgxrjljipi56ddf6ky1z5xnq6-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `21.3 GiB` | Independent NUN target |
| Candidate B `result-gnome` (`linuxPackages_latest` `7.3.7`) | `/nix/store/fhbwk28gn803lnjpvgdcbm7yrvf9sqc0-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305` | `21.8 GiB` | Independent GNOME target |
| Candidate B `result-production` (`linuxPackages_latest` `7.3.7`) | `/nix/store/vrxbbs8911mz6v4h8n2vja8lsh918zfy-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `22.0 GiB` | `+20.9 MiB` vs Gen 10; `+7.2 MiB` kernel delta over Candidate A |
| Candidate B production `specialisation.gnome` | `/nix/store/3vqcylf76graghbbfz2c31c9ddmnk5d6-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305` | `21.8 GiB` | Inside `result-production/specialisation/gnome` (`kernel -> 7.3.7`) |

- **Physical storage after Rev 3.1 Candidate A & B builds**: `/` `23G` used / `703G` free (4% of `726 GiB`); `/boot` `102M` used / `3.9G` free (3% of `4.0 GiB`).
