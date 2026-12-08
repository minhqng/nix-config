# Machine & State Inventory (`inspiron-7620`)

Hardware, partition, identity, and persistent state inventory for `inspiron-7620` (`x86_64-linux`).

## 1. Host & Hardware Baseline

- **Host**: `inspiron-7620` (Dell Inspiron 16 Plus 7620), `x86_64-linux`
- **CPU**: Intel Core i7-12700H (14 cores: 6 P-cores + 8 E-cores, 20 threads)
- **RAM / Swap**: `38Gi` physical memory; `zramSwap` 50% (`zstd`, no disk swap or hibernation)
- **GPU**: Intel Iris Xe (`8086:46a6`), PCI device `0000:00:02.0` (`i915`, VA-API `intel-media-driver`, Mesa Vulkan)
- **Wireless / Bluetooth**: Intel AX211 (`8086:51f0` `iwlwifi`, `8087:0033` USB BT, `powerOnBoot = false`)
- **Audio**: `sof-audio-pci-intel-tgl` over PipeWire + WirePlumber + RTKit
- **Fingerprint Reader**: Goodix `27c6:639c` (unsupported in pinned `libfprint-1.94.100`; disabled)
- **Displays**: Internal `eDP-1` (`BOE 0x09d5`, `3072x1920@60.001 Hz`); External `HDMI-1` (`ASUSTek COMPUTER INC VG34VQL3A S6LMDW009353`, `3440x1440`)
- **Boot & Kernel**: `systemd-boot` (`configurationLimit = 10`, timeout `3s`), rolling upstream stable kernel (`pkgs.linuxPackages_latest` -> Linux `7.3.7`), Lanzaboote `v1.2.0` (`enable = false` until firmware key enrollment)
- **UEFI / TPM**: UEFI 2.70 (Dell 1.00), `TPM2 Support: yes`

## 2. Partition & Btrfs Layout

| Device | Filesystem | Label | UUID / Size | Role |
|---|---|---|---|---|
| `/dev/nvme0n1p1`–`p4` | FAT32 / Microsoft / NTFS | `WIN_OS`, Recovery | Dual-boot Windows 11 | Untouched secondary OS |
| `/dev/nvme0n1p5` | FAT32 (`vfat`) | `NIXOSBOOT` | `E10C-B420`, `4.0 GiB` | Linux ESP mounted at `/boot` |
| `/dev/nvme0n1p6` | Btrfs | `nixos` | `ed9c04ef-5f2b-42cf-988c-c05eb50dfd20`, `726.00 GiB` | Linux root subvolid 5 (`/`) with `home` & `nix` subvolumes (`compress=zstd:3,noatime,discard=async`) |

## 3. Identity & Preserved User State

- **User**: `minhqng`, `UID=1000`, primary `GID=100` (`users`)
- **Baseline groups**: `users`, `wheel`, `networkmanager`, `docker`, `libvirtd` (`input` deliberately omitted; isolated `uinput_proxy` system user handles `fcitx5-lotus-server@minhqng.service`)
- **Subordinate IDs (`/etc/subuid`, `/etc/subgid`)**: `minhqng:100000:65536`
- **Preserved persistent paths**: `~/.config/antigravity`, `~/.local/bin/agy`, `~/.config/Code/User/` (merged mutable settings), `~/.vscode/argv.json`, `~/.config/dconf/user` (GNOME preferences unmanaged by HM), `~/.config/monitors.xml`, `~/.config/mimeapps.list`, `~/.config/mozilla/firefox/`, `~/.config/BraveSoftware/Brave-Origin/`, `~/.local/share/keyrings/`, `~/.config/fcitx5/`, plus optional `~/.local/share/fonts/private/` when populated.
- **Home Manager**: Integrated via NixOS (`home-manager-minhqng.service`), managing `~/.bashrc`, `~/.bash_profile`, `~/.profile`, `~/.config/git/config`, `~/.config/ghostty/{config,themes/*}`, `~/.config/fastfetch/{config.jsonc,profiles/*,logos/*}`, `~/.config/starship.toml`, and `~/.config/environment.d/10-home-manager.conf`.
