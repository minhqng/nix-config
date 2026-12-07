# Software Manifest (`inspiron-7620`)

Inventory synchronized against evaluated and built candidate closures on pinned `nixpkgs` (`c555305170f8`), `noctalia`, `umbriel`, `luciole`, `llm-agents`, `nix-index-database`, and `lanzaboote`.

## 1. Shared Graphical Applications

| Application | Attribute / Module | Built Version | Ownership |
|---|---|---|---|
| Brave Origin | `pkgs.brave-origin` | `1.100.59` | HM (`modules/home/applications.nix`) |
| Firefox | `programs.firefox.enable` | `161.0` | NixOS (`hosts/inspiron-7620/common.nix`) |
| Ghostty | `programs.ghostty` | `1.4.0` | HM (`modules/home/terminal.nix`) |
| Visual Studio Code | `programs.vscode` | `1.148.0` | HM (`modules/home/vscode.nix`) |
| Android Studio | `pkgs.android-studio` | `2026.2.2.11` | HM (`modules/home/development.nix`) |
| ONLYOFFICE Desktop Editors | `pkgs.onlyoffice-desktopeditors` (+ 275 extra font files) | `10.0.0` | HM (`modules/home/applications.nix`) |
| PdfCraft | `pkgs.pdfcraft` | `0.21.1` | HM (`modules/home/applications.nix`) |
| Zoom Workplace | `programs.zoom-us.enable` | `7.2.5.6661` | NixOS (`hosts/inspiron-7620/common.nix`) |
| Mission Center | `pkgs.mission-center` | `1.2.0` | HM (`modules/home/applications.nix`) |
| Podman Desktop | `pkgs.podman-desktop` | `1.30.7` | HM (`modules/home/applications.nix`) |
| Virtual Machine Manager | `programs.virt-manager.enable` | `5.1.0` | NixOS (`modules/nixos/virtualization.nix`) |
| Seahorse | `programs.seahorse.enable` | `47.0.1` | NixOS (`modules/nixos/keyring.nix`) |
| mpv | `pkgs.mpv` | `0.42.0` | HM (`modules/home/applications.nix`) |
| Print Settings GUI | `programs.system-config-printer.enable` | `1.5.18` | NixOS (`modules/nixos/printing.nix`) |
| Shared GNOME Utilities (`baobab` `50.0`, `gnome-calculator` `51.1`, `gnome-characters` `51.0`, `gnome-clocks` `51.0`, `gnome-disk-utility` `46.1`, `gnome-font-viewer` `50.0`, `gnome-logs` `50.0`, `gnome-text-editor` `51.0`, `gnome-weather` `50.0`, `loupe` `51.0`, `simple-scan` `50.0`, `snapshot` `51.0`) | Auto in GNOME; explicit in NUN (`programs.gnome-disks` + `systemPackages`) | See left | GNOME built-in / `profiles/desktop-nun.nix` |

## 2. Desktop-Specific Components

### NUN (`profiles/desktop-nun.nix`, `modules/home/desktop/nun/*`, `assets/*`)
- `umbriel` `0.1.0` (`d8be2f4`) + `xdg-desktop-portal-umbriel` `0.1.0` + `xdg-desktop-portal-gtk` `1.15.3`
- `noctalia` `v5.6.0` (`6025fe6`) + custom Mineral Jade / Glacier / AurumSlate palettes & static wallpapers
- `luciole` `1.0.0` (`568413e`)
- `noctalia-greeter` `1.7.1` + `greetd` + `adwaita-icon-theme` cursor theme
- `nixos-icons` monochrome NixOS SVG launcher emblem (`nix-snowflake-white.svg`)
- `gvfs` + `udisks2` + `glib.bin` (`gapplication` for `DBusActivatable` GNOME entries such as `org.gnome.Weather`)
- `nix-config-state` `1.0.0` ([`tools/desktop-state-sync/`](../tools/desktop-state-sync) + `gitleaks` `8.30.1` runtime check in `modules/home/desktop/nun/state-sync.nix`)

### GNOME (`profiles/desktop-gnome.nix`)
- `gdm`, `gnome-shell` `51.1`, `mutter` `51.1`, `nautilus` `51.1`, `xdg-desktop-portal-gnome` `51.0`, `sushi`
- **Excluded GNOME apps**: `decibels`, `epiphany`, `gnome-calendar`, `gnome-connections`, `gnome-console`, `gnome-contacts`, `gnome-maps`, `gnome-music`, `gnome-system-monitor`, `gnome-tour`, `papers`, `showtime`
- **Disabled GNOME background services**: `gnome-remote-desktop`, `gnome-user-share`, `rygel`, `gnome-browser-connector`

## 3. Fonts

- Declared in [`modules/nixos/fonts.nix`](../modules/nixos/fonts.nix): `inter`, `nerd-fonts.jetbrains-mono` `3.5.0+2.304`, `noto-fonts` `2026.11.01`, `noto-fonts-cjk-sans` `2.004`, `noto-fonts-cjk-serif` `2.003`, `noto-fonts-color-emoji` `2.051`, `liberation_ttf` `2.1.5`, `carlito` `20130920`, `caladea` `20130214`, `stix-two` `2.13`.
- ONLYOFFICE embedded non-symlink copy (`onlyoffice-fonts-dir`): 275 font files generated from the core multilingual packages above.
- Private Windows font directory supported via standard user fontconfig search path `~/.local/share/fonts/private/` (kept outside Git and `/nix/store`).

## 4. Infrastructure, Virtualization, Input Method, and Backup

- **Kernel & Hardware**: Linux `7.3.7` (`pkgs.linuxPackages_latest`; Gen 10 baseline is `6.18.66` with bound PCI driver `i915` on `0000:00:02.0`), `i915`, `intel-media-driver` `26.3.5`, `mesa` `26.3.1`, `linux-firmware` `20261124-zstd`, `pipewire`, `wireplumber`, `rtkit`, `power-profiles-daemon`, `upower`, `fwupd`.
- **Security & Secret Service**: `gnome-keyring` `50.0`, `libsecret`, `gnupg` `2.4.9`, `openssh` client (`sshd` disabled), `sbctl` `0.18` (+ `lanzaboote` v1.2.0 inactive).
- **Input Method**: `fcitx5` `5.1.23`, `fcitx5-lotus` `6.1.1`.
- **Printing & Scanning**: `cups` `2.4.20`, `cups-filters` `2.0.1`, `cups-browsed` `2.1.1`, `avahi` `0.8`, `sane-airscan` `0.99.38`.
- **Containers**: `docker` `29.9.3` (with bundled `docker-compose` `5.8.0` and `docker-buildx` `0.38.1`), `podman` `6.2.1`.
- **Virtualization**: `libvirt` `12.8.0`, `qemu-host-cpu-only` (`qemu_kvm`) `11.1.2`, `OVMF` `202611`, `swtpm` `0.10.1-unstable-2026-05-21`, `virtiofsd` `1.14.0`, SPICE USB redirection.
- **Backup**: `btrbk` `0.32.7`, `restic` `0.20.0`.
- **Nix Acquisition & Compatibility**: `nix-index` `0.1.11` + prebuilt database, `nix-ld` `2.0.7`, `llm-agents` registry (`agents`).

## 5. NixOS Core Defaults + System CLI & Diagnostic Tooling

- **Retained NixOS defaults (`environment.corePackages` / `defaultPackages`)**: `coreutils-full`, `findutils`, `gnugrep`, `gnused`, `gawk`, `bashInteractive`, `procps`, `util-linux`, `iproute2`, `iputils`, `gnutar`, `gzip`, `bzip2`, `xz`, `zstd`, `less`, `curl`, `rsync`, `strace`, `acl`, `attr`, `diffutils`, `which`, `perl`, `man-db`, `texinfoInteractive`.
- **Added docs (`modules/nixos/tools.nix`)**: `man-pages` `6.20`, `man-pages-posix` `2017a`.
- **General admin**: `git` `2.56.1`, `vim` `9.2.1252`, `nano` `9.3`, `wget`, `file` `5.48`, `tree` `2.3.2`, `jq` `1.8.2`, `yq-go` `4.54.1`, `moreutils` `0.70`, `pv` `1.12.7`, `openssl` `3.5.9`, `gnupg` `2.4.9`, `ripgrep`, `fd`.
- **Process/perf**: `btop` `1.4.8`, `htop` `3.5.3`, `iotop` `0.6`, `sysstat` `12.8.1`, `lsof` `4.99.7`, `smem` `1.5`, `perf` `7.3.7`, `stress-ng` `0.22.02`, `psmisc` `23.7`.
- **Networking (`modules/nixos/networking.nix`)**: `dig` (`bind` `9.20.31`), `mtr` `0.96` (setcap wrapper), `traceroute` `2.1.6`, `tcpdump` `4.99.7`, `nmap` `7.991`, `netcat-openbsd` `1.238-1`, `socat` `1.8.1.3`, `iperf3` `3.21`, `ethtool` `7.2`, `iw` `6.17`, `whois` `5.6.6`, `ldns` `1.9.2`.
- **Storage & archives**: `btrfs-progs` `7.3`, `parted` `3.8`, `gptfdisk` `1.0.10`, `e2fsprogs` `1.47.4`, `dosfstools` `4.2`, `exfatprogs` `1.4.5`, `ntfs3g` `2026.9.28`, `xfsprogs` `7.2.1`, `lvm2` `2.03.41`, `cryptsetup` `2.8.8`, `smartmontools` `7.5`, `nvme-cli` `2.16`, `efibootmgr` `18`, `ncdu` `2.13.0`, `testdisk` `7.2`, `zip` `3.0`, `unzip` `6.0`, `_7zz` `26.06`, `lz4` `1.10.0`, `libarchive` `3.8.10`.
- **Hardware diagnostics**: `pciutils` `3.15.0`, `usbutils` `019`, `dmidecode` `3.7`, `hwinfo` `26.0`, `lm_sensors`, `mesa-demos` `9.0.0`, `vulkan-tools` `1.4.363.0`, `libva-utils` `2.24.0`, `intel-gpu-tools` `2.6`, `drm_info` `2.10.0`, `nvtop` `3.4.0`, `powertop` `2.16.1`, `turbostat` `7.3.7` (tracks `boot.kernelPackages`), `alsa-utils` `1.2.16`, `v4l-utils` `1.32.0`, `brightnessctl` `0.5.1`, `libinput` `1.31.3`, `fwupd`.
- **Nix inspection & ELF tools**: `nix-tree` `0.8.0`, `nix-output-monitor` `2.2.0`, `nvd` `0.2.4`, `patchelf` `0.15.2`, `binutils` `2.46`, `pax-utils` `1.3.11`.

## 6. User Shell, Toolchains, IDE, and Repository DevShell

- **Shell & modern CLI (HM)**: `bash`, `starship` `1.27.0` (`catppuccin-powerline` preset), `direnv` `2.38.2` + `nix-direnv` `3.2.0`, `tmux` `3.8`, `fzf` `0.75.0`, `zoxide` `0.10.0`, `eza` `0.23.5` (aliases disabled), `bat` `0.27.0`, `delta` `0.23.0`, `gh` `2.106.0`, `dust` `1.2.8`, `duf` `0.9.1`, `tealdeer` `1.9.1`, `fastfetch` `2.71.0`, `lazygit` `0.66.3`, `glow` `3.0.0`, `hyperfine` `2.0.0`.
- **C/C++**: `gcc` `16.2.0`, `gdb` `17.2`, `gnumake` `4.4.1`, `cmake` `4.5.0`, `ninja` `1.13.2`, `pkg-config` `0.29.2`, `clang-tools` `21.1.8` (`clangd` / `clang-format`), `valgrind` `3.27.1`.
- **Python**: `python315` `3.15.2`, `uv` `0.13.10`, `ruff` `0.17.4`.
- **Node.js**: `nodejs` `24.22.3` (`npm` `11.19.1`, `npx`, user-writable prefix `~/.local/share/npm`).
- **Android / Kotlin**: `android-studio` `2026.2.2.11`, `android-tools` `37.0.0p1` (no global JDK/Gradle/Kotlin compiler or `android-studio-full`).
- **VS Code Extensions**: `jnoortheen.nix-ide` `0.5.13` (`nixd` `2.9.4` in `home.packages`), `llvm-vs-code-extensions.vscode-clangd` `0.6.0`, `ms-python.python` `2026.10.0`, `ms-python.vscode-pylance` `2026.4.1`, `charliermarsh.ruff` `2026.98.0`, `timonwong.shellcheck` `0.40.1`, `editorconfig.editorconfig` `0.18.2`, `vadimcn.vscode-lldb` `1.12.2`.
- **Repository devShell**: `nixd` `2.9.4`, `nixfmt` `1.5.0`, `treefmt`, `statix` `0.6.0-unstable-2026-11-20`, `deadnix` `1.3.2`, `gitleaks` `8.30.1`, `shellcheck` `0.11.0`, `nix-diff` `1.0.21`, `actionlint` `1.7.12`.

## 7. On-Demand / Conditional & Excluded Scope

- **On-demand via `nix run agents#...`**: `opencode` `2.4.5`, `antigravity-cli` `1.5.25`, `codex` `0.174.0`, `claude-code` `2.1.337`.
- **Conditionally blocked / unprovisioned**: Restic automated timer (needs encrypted repo destination + secret), Lanzaboote key enrollment, Goodix `27c6:639c` fingerprint login (unsupported in `libfprint-1.94.100`), proprietary printer drivers.
- **Explicitly excluded**: LibreOffice, Google Chrome, Chromium, NUR, Flatpak, Distrobox, `steam-run`, `stylix`, `flake-parts`, Snowfall, `sops-nix` placeholder secrets, Kubernetes/cloud CLIs (`kubectl`, `helm`, `awscli`, `terraform`, etc.), global `numpy`/`pytorch`/`jupyter`, Docker Desktop, Portainer, GNOME Boxes, VirtualBox, guest VMs/ISOs.
