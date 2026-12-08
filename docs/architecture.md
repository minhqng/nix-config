# System Architecture (`inspiron-7620`)

## 1. Core Architectural Principles

1. **Single consolidated desktop**: `nixosConfigurations.inspiron-7620` uses curated Full GNOME (`modules/nixos/gnome.nix`) as the sole desktop environment with GDM, GNOME Shell, Mutter, Nautilus, and standard GNOME/GTK portals.
2. **Unified identity & state**: Single user `minhqng` (UID `1000`, GID `100`, `/home/minhqng`), `en_US.UTF-8` English-only locale, `Asia/Ho_Chi_Minh` timezone, GNOME Keyring Secret Service, persistent browser profiles (Firefox and Brave Origin), Fcitx5 user data, and user development toolchains. GNOME user `dconf` settings stay unmanaged by Home Manager so existing user preferences persist safely across rebuilds.
3. **Native module policy**: Uses native NixOS modules (`boot`, `services.displayManager.gdm`, `services.desktopManager.gnome`, `services.btrbk`, `virtualisation.docker`, `virtualisation.podman`, `virtualisation.libvirtd`) and upstream flake modules (`home-manager`, `nix-index-database`, `lanzaboote`) with zero wrapper frameworks.
4. **Explicit single ownership**:
   - System Git (`programs.git.enable = true`) is provided for root/recovery while Home Manager manages user Git preferences with `programs.git.package = null`.
   - Ghostty and Fastfetch configuration remain strictly owned by Home Manager ([`modules/home/terminal.nix`](../modules/home/terminal.nix), [`modules/home/fastfetch.nix`](../modules/home/fastfetch.nix)).
   - Core GNOME utilities (`gnome-disks`, `gnome-weather`, `gnome-calculator`, `gnome-text-editor`, `loupe`, `snapshot`, `baobab`, `simple-scan`, etc.) are provided directly by `services.desktopManager.gnome`, while `mpv` (user media player) lives in `modules/home/applications.nix` and `seahorse` (keyring manager) lives in `modules/nixos/keyring.nix`.

## 2. Flake Dependency Graph

| Input | Purpose | Follow Policy |
|---|---|---|
| `nixpkgs` | Base OS & packages (`nixos-unstable`) | Authoritative base |
| `home-manager` | Integrated user environment | Follows `nixpkgs` |
| `treefmt-nix` | Reproducible `nixfmt` formatting check | Follows `nixpkgs` |
| `llm-agents` | On-demand CLI coding agents (`nix run agents#...`) | Upstream pin |
| `nix-index-database` | Prebuilt `nix-locate` index for `nixpkgs` | Follows `nixpkgs` |
| `lanzaboote` (`v1.2.0`) | Deferred UEFI Secure Boot readiness | Follows `nixpkgs` |

Authoritative binary caches configured in [`modules/nixos/nix.nix`](../modules/nixos/nix.nix):
- `https://cache.nixos.org/`
- `https://cache.numtide.com` (`niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=`)

`nix.settings.trusted-users` remains restricted to `[ "root" ]` (NixOS default). Normal users benefit from declared system caches without gaining root-equivalent daemon trust.

## 3. Desktop & Input Method Architecture

- **Display manager / login**: GDM (`services.displayManager.gdm.enable = true`)
- **Compositor, shell & file manager**: `mutter` + `gnome-shell` + `nautilus` (`services.desktopManager.gnome.enable = true`)
- **Curated exclusions**: `decibels`, `epiphany`, `gnome-calendar`, `gnome-connections`, `gnome-console`, `gnome-contacts`, `gnome-maps`, `gnome-music`, `gnome-system-monitor`, `gnome-tour`, `papers`, `showtime` (Ghostty, Mission Center, and PdfCraft replace Console, System Monitor, and Papers).
- **Disabled background services**: `gnome-browser-connector`, `gnome-remote-desktop`, `gnome-user-share`, `rygel`.
- **XDG Portals**: Standard `xdg-desktop-portal-gnome`, `xdg-desktop-portal-gtk`, and `gnome-keyring.portal`.
- **Fcitx5 Lotus input (`modules/nixos/input-method.nix`)**: `waylandFrontend = false` (`GTK_IM_MODULE`/`QT_IM_MODULE=fcitx`, `XMODIFIERS=@im=fcitx`) paired with `fcitx5-lotus-server@minhqng.service` running under the dedicated `uinput_proxy` system user (`hardware.uinput.enable = true`), keeping normal user `minhqng` out of the `input` group.

## 4. Credentials, Keyring, and Browsers

- **Secret Service provider**: `services.gnome.gnome-keyring.enable = true` + `programs.seahorse.enable = true` + `libsecret`.
- **Login unlock**: GDM unlocks GNOME Keyring automatically via `pam_gnome_keyring` (`gdm-password` / `login`).
- **SSH agent**: `gcr-ssh-agent` provided with `gnome-keyring`; OpenSSH server (`services.openssh.enable`) is disabled.
- **Browsers**: `firefox` and `brave-origin` share persistent home profiles (`~/.config/mozilla/firefox`, `~/.config/BraveSoftware/Brave-Origin`) without unrequested `--password-store` overrides or Chromium/Chrome duplication.

## 5. Containers & Virtualization Separation

- **Docker Engine** (`virtualisation.docker.enable = true`, `enableOnBoot = false`): owns `/run/docker.sock` with bundled `docker compose` and `docker buildx` plugins; `minhqng` is in `docker`.
- **Podman** (`virtualisation.podman.enable = true`, `dockerCompat = false`, `dockerSocket.enable = false`): rootless container engine with DNS enabled on `podman*` interfaces and user socket `/run/user/1000/podman/podman.sock`. Preserve existing `100000:65536` `subuid`/`subgid` allocations.
- **Podman Desktop**: GUI connecting to Docker and rootless Podman on their distinct endpoints; no Kubernetes cluster or Podman machine provisioned.
- **KVM/QEMU/libvirt** (`modules/nixos/virtualization.nix`): uses `qemu_kvm` (`x86_64` host KVM), `OVMF` firmware metadata, `swtpm`, `virtiofsd`, SPICE USB redirection, `onBoot = "ignore"`, and `virt-manager` with zero pre-provisioned guest ISOs or VMs.

## 6. Storage, Boot, Secure Boot, and Recovery Layers

- **Btrfs layout**: Preserves Windows partitions (`nvme0n1p1`–`p4`), Linux ESP (`nvme0n1p5`, 4 GiB at `/boot`), and Linux Btrfs top-level root (`nvme0n1p6`, 726 GiB) with existing subvolumes (`home`, `nix`, etc.) mounted with `compress=zstd:3,noatime,discard=async`, plus monthly `btrfs scrub`.
- **Memory**: `zramSwap` 50% RAM with `zstd` (no disk swap or hibernation).
- **Boot**: `systemd-boot` with `configurationLimit = 10`, 3-second timeout. Shared rolling stable kernel policy (`boot.kernelPackages = pkgs.linuxPackages_latest;` in [`modules/nixos/boot.nix`](../modules/nixos/boot.nix)) tracks upstream stable Linux cleanly with `cache.nixos.org` binary cache coverage.
- **Lanzaboote readiness**: [`modules/nixos/secure-boot.nix`](../modules/nixos/secure-boot.nix) integrates `lanzaboote` v1.2.0 and `sbctl`, kept `enable = false` until firmware key enrollment (see [`docs/runbooks/secure-boot.md`](runbooks/secure-boot.md)). Evaluation tests confirm Lanzaboote override readiness cleanly.
- **Backups**: Daily `btrbk` read-only snapshots of `/home` to `/.snapshots` (`snapshot_preserve_min = "2d"`, `snapshot_preserve = "14d 4w"`); `restic` CLI installed for encrypted off-device backups once external destination and secrets are supplied.

## 7. Hardware & Peripherals

- **Platform**: Intel Core i7-12700H (`i915` Intel Iris Xe + `intel-media-driver`), AX211 Wi-Fi/BT (`powerOnBoot = false`), SOF audio over PipeWire/WirePlumber/RTKit, `power-profiles-daemon`, `upower`, `fwupd`.
- **32-bit subsystem audit**: Disabled `hardware.graphics.enable32Bit` and `services.pipewire.alsa.support32Bit` because no approved application requires host 32-bit GL/ALSA (Android Studio provides its own FHS 32-bit runtime libraries).
- **WebHID**: Systemd `70-uaccess.rules` already handles FIDO/smartcard/wallet/ADB/fastboot; [`modules/nixos/hardware/webhid.nix`](../modules/nixos/hardware/webhid.nix) adds a `70-webhid-uaccess.rules` active-seat `uaccess` rule for generic `hidraw` devices while excluding security tokens, smartcards, and hardware wallets.
- **Printing & scanning**: CUPS bound strictly to `localhost:631`, Avahi IPv4 `.local` mDNS discovery (`openFirewall = true`), `sane-airscan` for driverless scanning, and `system-config-printer` GUI.
