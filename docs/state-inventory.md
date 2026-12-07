# Machine & State Inventory (`inspiron-7620`)

Observed pre-activation baseline and post-build candidate metrics on `2026-12-07`.

## 1. Host & Booted Baseline

- **Host**: `inspiron-7620` (Dell Inspiron 16 Plus 7620), `x86_64-linux`
- **CPU**: Intel Core i7-12700H (14 cores: 6 P-cores + 8 E-cores, 20 threads)
- **RAM / Swap**: `38Gi` physical memory reported by `free`/`lsblk`; `19Gi` `zram0` (`zstd`, 50%)
- **GPU**: Intel Iris Xe (`8086:46a6`, `i915` kernel driver)
- **Wireless / Bluetooth**: Intel AX211 (`8086:51f0` `iwlwifi`, `8087:0033` USB BT)
- **Audio**: `sof-audio-pci-intel-tgl`
- **Fingerprint Reader**: Goodix `27c6:639c` (unsupported in pinned `libfprint-1.94.100`)
- **Displays (from live environment / `~/.config/monitors.xml`)**: Internal `eDP-1` (`BOE 0x09d5`, `3072x1920`); External tested earlier: `HDMI-1` (`AUS VG34VQL3A`, `3440x1440@99.982`)
- **Active OS**: NixOS `27.05.20261201.c555305 (Axolotl)`, `nix (Nix) 2.35.6`
- **Booted & Current System**: `/nix/store/8gs4nn5aa5pn7kdw7cl0f87qw7n83h7f-nixos-system-inspiron-7620-27.05.20261201.c555305` (Generation 7)
- **Retained System Generations**: 1–7 in `/nix/var/nix/profiles/system` with matching entries in `/boot/loader/entries/`
- **UEFI / Secure Boot / TPM**: UEFI 2.70 (Dell 1.00), `systemd-boot 262.2`, `Secure Boot: disabled (unknown)`, `TPM2 Support: yes`

## 2. Partition & Btrfs Layout

| Device | Filesystem | Label | UUID / Size | Role |
|---|---|---|---|---|
| `/dev/nvme0n1p1`–`p4` | FAT32 / Microsoft / NTFS | `WIN_OS`, Recovery | Dual-boot Windows 11 | Untouched secondary OS |
| `/dev/nvme0n1p5` | FAT32 (`vfat`) | `NIXOSBOOT` | `E10C-B420`, `4.0 GiB` | Linux ESP mounted at `/boot` |
| `/dev/nvme0n1p6` | Btrfs | `nixos` | `ed9c04ef-5f2b-42cf-988c-c05eb50dfd20`, `726.00 GiB` | Linux root subvolid 5 (`/`), holding `home` (256), `nix` (257), `srv` (258), `tmp` (261), `var/tmp` (262), etc. |

## 3. Identity & Preserved User State

- **User**: `minhqng`, `UID=1000`, primary `GID=100` (`users`)
- **Baseline groups**: `users`, `wheel`, `networkmanager` (candidate adds `docker` and `libvirtd`; `input` deliberately omitted)
- **Subordinate IDs (`/etc/subuid`, `/etc/subgid`)**: `minhqng:100000:65536`
- **Preserved persistent paths**: `~/.config/antigravity`, `~/.local/bin/agy`, `~/.config/Code/User/` (has `globalStorage`, no conflicting `settings.json`), `~/.vscode/argv.json`, `~/.config/mimeapps.list` (`firefox.desktop` default), Firefox & Brave profiles, `~/.config/fcitx5/profile` (`keyboard-us` + `DefaultIM=lotus`), `~/.local/share/fonts/private/` (empty/user-managed when populated).
- **Home Manager**: Active (`home-manager-minhqng.service`), managing `~/.bashrc`, `~/.bash_profile`, `~/.profile`, `~/.config/git/config`, `~/.config/ghostty/config`, `~/.config/starship.toml`, `~/.config/environment.d/10-home-manager.conf`.

## 4. Measured Candidate Closures & Physical Storage

| Target | Store Path | Closure Size (NAR) | Notes |
|---|---|---:|---|
| Baseline (Gen 7) | `/nix/store/8gs4nn5aa5pn7kdw7cl0f87qw7n83h7f-nixos-system-inspiron-7620-27.05.20261201.c555305` | `11.6 GiB` | Existing GNOME baseline |
| `result-nun` | `/nix/store/im935y1j1kpw97vk8qqhln7873ifv3p8-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `21.3 GiB` | Independent NUN-only candidate |
| `result-gnome` | `/nix/store/r6q8j1bh889s1yis8j332gygx9zjkpzb-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305` | `21.8 GiB` | Independent GNOME-only candidate |
| `result-production` (parent NUN + GNOME spec) | `/nix/store/h84bj0qipxdpilmrw9vdnfl4yiab9lqs-nixos-system-inspiron-7620-NUN-27.05.20261201.c555305` | `22.0 GiB` | Combined production candidate |
| Production GNOME specialisation | `/nix/store/l39jjii503sy8xikidirngplwzrwwr20-nixos-system-inspiron-7620-GNOME-27.05.20261201.c555305` | `21.8 GiB` | Inside `result-production/specialisation/gnome` |
| Incremental GNOME set difference (`C_G \ C_N`) | 190 paths | `697.9 MiB` (`731,757,832 B`) | Top path: `webkitgtk-2.54.3` (`170.1 MiB`) |

- **Physical Btrfs usage (`btrfs filesystem usage /`)**:
  - Before candidate builds: `11.76 GiB` used (`713.73 GiB` free)
  - After all 3 candidate builds: `20.96 GiB` used (`703.01 GiB` free, ~3% of `726 GiB`, well above the 15% free reserve target)
- **ESP (`/boot`)**: `160 MiB` used / `3.9 GiB` free (4%, pre-activation)
- **Baseline listening sockets (`ss -tuln`)**: CUPS on `127.0.0.1:631` & `[::1]:631`, Avahi mDNS on UDP `5353`, DHCPv6 client on `wlp0s20f3:546`, local ephemeral IDE/agent loopback sockets; zero failed systemd units.
