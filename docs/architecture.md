# System Architecture (`inspiron-7620`)

## 1. Core Architectural Principles

1. **One installation, two isolated desktops**: `nixosConfigurations.inspiron-7620` uses Full NUN as the parent configuration and provides Full GNOME as a non-inherited specialisation (`specialisation.gnome.inheritParentConfig = false`). Switching desktops happens cleanly across reboots via the bootloader menu rather than live session replacement.
2. **Unified identity & state**: Both NUN and GNOME share UID `1000` (`minhqng`), GID `100` (`users`), `/home/minhqng`, `en_US.UTF-8` English-only locale, `Asia/Ho_Chi_Minh` timezone, GNOME Keyring Secret Service, browser profiles (Firefox and Brave Origin), Fcitx5 user data, and user development toolchains.
3. **Native module policy**: Uses native NixOS modules (`boot`, `services.displayManager.noctalia-greeter`, `services.desktopManager.gnome`, `services.btrbk`, `virtualisation.docker`, `virtualisation.podman`, `virtualisation.libvirtd`) and upstream flake modules (`noctalia`, `umbriel`, `luciole`, `nix-index-database`, `lanzaboote`) with zero wrapper frameworks.
4. **Explicit single ownership**:
   - System Git (`programs.git.enable = true`) is provided for root/recovery while Home Manager manages user Git preferences with `programs.git.package = null`.
   - Noctalia systemd user unit (`umbriel-session.target`) is enabled exclusively at the NixOS level (`profiles/desktop-nun.nix`); Home Manager sets `programs.noctalia.systemd.enable = false` to prevent dual user units.
   - Ghostty and Fastfetch configuration remain strictly owned by Home Manager ([`modules/home/terminal.nix`](../modules/home/terminal.nix), [`modules/home/fastfetch.nix`](../modules/home/fastfetch.nix)); Noctalia templates enable only built-in Luciole palette sync (`builtin_ids = [ "luciole" ]`), while community templates remain empty (`community_ids = []`). As a deliberate application-level exception to NUN-only desktop styling, Ghostty shares the Mineral Jade visual identity across both NUN and GNOME (`0.92` + Wayland blur on NUN vs `0.96` without blur on GNOME) while keeping Noctalia, Umbriel, Luciole, and desktop-state sync completely excluded from GNOME.
   - GNOME utilities installed automatically by `services.desktopManager.gnome` are not duplicated in GNOME; NUN exposes the shared utilities explicitly via `profiles/desktop-nun.nix` (`programs.gnome-disks` + utility list), while `mpv` (shared) lives in `modules/home/applications.nix` and `seahorse` (shared) lives in `modules/nixos/keyring.nix`.

## 2. Flake Dependency Graph

| Input | Purpose | Follow Policy |
|---|---|---|
| `nixpkgs` | Base OS & packages (`nixos-unstable`) | Authoritative base |
| `home-manager` | Integrated user environment | Follows `nixpkgs` |
| `treefmt-nix` | Reproducible `nixfmt` formatting check | Follows `nixpkgs` |
| `noctalia` (`cachix`) | Upstream Noctalia Shell NixOS & HM modules + Cachix cache compatibility | Upstream pin |
| `umbriel` (`cachix`) | Upstream Umbriel compositor NixOS & HM modules | Upstream pin |
| `luciole` (`cachix`) | Upstream Luciole file manager & portal NixOS & HM modules | Upstream pin |
| `llm-agents` | On-demand CLI coding agents (`nix run agents#...`) | Upstream pin |
| `nix-index-database` | Prebuilt `nix-locate` index for `nixpkgs` | Follows `nixpkgs` |
| `lanzaboote` (`v1.2.0`) | Deferred UEFI Secure Boot readiness | Follows `nixpkgs` |

Authoritative binary caches configured in [`modules/nixos/nix.nix`](../modules/nixos/nix.nix):
- `https://cache.nixos.org/`
- `https://noctalia.cachix.org` (`noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=`)
- `https://cache.numtide.com` (`niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=`)

`nix.settings.trusted-users` remains restricted to `[ "root" ]` (NixOS default). Normal users benefit from declared system caches without gaining root-equivalent daemon trust.

## 3. Desktop Isolation Matrix

| Subsystem | NUN (`profiles/desktop-nun.nix`) | GNOME (`profiles/desktop-gnome.nix`) |
|---|---|---|
| Display manager / login | `noctalia-greeter` + `greetd` | GDM |
| Compositor & shell | `umbriel` + `noctalia` (`umbriel-session.target`) | `mutter` + `gnome-shell` |
| File manager | `luciole` + `gvfs` + `udisks2` | `nautilus` (built-in GNOME) |
| Polkit agent | Noctalia native agent (`shell.polkit_agent = true`) | GNOME Shell built-in agent |
| Lockscreen & idle | Noctalia lockscreen (`lock_before_suspend = true`, lock 5m, screen off 10m, battery suspend 20m) | GNOME Shell / Settings Daemon |
| XDG Portals | `ScreenCast`/`Screenshot`: Umbriel; `FileChooser`: Luciole -> GTK; `OpenURI`/`Settings`: GTK; `Secret`: `gnome-keyring` | Standard `gnome` + `gtk` + `gnome-keyring` |
| Fcitx5 IM mode | `waylandFrontend = true` (no `GTK_IM_MODULE`/`QT_IM_MODULE`) | `waylandFrontend = false` (`GTK_IM_MODULE`/`QT_IM_MODULE`) |
| Lotus helper | None (`umbriel` provides `zwp_virtual_keyboard_v1`) | `fcitx5-lotus-server@minhqng.service` + `uinput_proxy` + `hardware.uinput` |
| Home Manager desktop module | [`modules/home/desktop/nun.nix`](../modules/home/desktop/nun.nix) (`nun/{noctalia,umbriel,luciole}.nix`, Mineral Jade tokens) | [`modules/home/desktop/gnome.nix`](../modules/home/desktop/gnome.nix) |
| Boot label tag | `NUN` | `GNOME` |

## 4. Credentials, Keyring, and Browsers

- **Secret Service provider**: `services.gnome.gnome-keyring.enable = true` + `programs.seahorse.enable = true` + `libsecret`.
- **Login unlock**:
  - GDM unlocks GNOME Keyring via `pam_gnome_keyring` (`gdm-password` / `login`).
  - `greetd` (`noctalia-greeter`) includes/substacks `login` in `/etc/pam.d/greetd`, inheriting `/etc/pam.d/login`'s `pam_gnome_keyring.so` lines. Runtime confirmation after activation is tracked in [`tests/acceptance.md`](../tests/acceptance.md).
- **SSH agent**: `gcr-ssh-agent` provided with `gnome-keyring`; OpenSSH server (`services.openssh.enable`) is disabled.
- **Browsers**: `firefox` and `brave-origin` share identical versions (`161.0` and `1.100.59`) and persistent home profiles across both desktops without unrequested `--password-store` overrides or Chromium/Chrome duplication.

## 5. Containers & Virtualization Separation

- **Docker Engine** (`virtualisation.docker.enable = true`, `enableOnBoot = false`): owns `/run/docker.sock` with bundled `docker compose` and `docker buildx` plugins; `minhqng` is in `docker`.
- **Podman** (`virtualisation.podman.enable = true`, `dockerCompat = false`, `dockerSocket.enable = false`): rootless container engine with DNS enabled on `podman*` interfaces and user socket `/run/user/1000/podman/podman.sock`. Preserve existing `100000:65536` `subuid`/`subgid` allocations.
- **Podman Desktop**: shared GUI connecting to Docker and rootless Podman on their distinct endpoints; no Kubernetes cluster or Podman machine provisioned.
- **KVM/QEMU/libvirt** (`modules/nixos/virtualization.nix`): uses `qemu_kvm` (`x86_64` host KVM), `OVMF` firmware metadata, `swtpm`, `virtiofsd`, SPICE USB redirection, `onBoot = "ignore"`, and `virt-manager` with zero pre-provisioned guest ISOs or VMs.

## 6. Storage, Boot, Secure Boot, and Recovery Layers

- **Btrfs layout**: Preserves Windows partitions (`nvme0n1p1`–`p4`), Linux ESP (`nvme0n1p5`, 4 GiB at `/boot`), and Linux Btrfs top-level root (`nvme0n1p6`, 726 GiB) with existing subvolumes (`home`, `nix`, etc.) mounted with `compress=zstd:3,noatime,discard=async`, plus monthly `btrfs scrub`.
- **Memory**: `zramSwap` 50% RAM with `zstd` (no disk swap or hibernation).
- **Boot**: `systemd-boot` with `configurationLimit = 10` (retaining Generation 10 alongside recent candidate generations across the 4 GiB ESP), 3-second timeout, NUN default, `specialisation.gnome` alternative entry. Shared rolling stable kernel policy (`boot.kernelPackages = pkgs.linuxPackages_latest;` in [`modules/nixos/boot.nix`](../modules/nixos/boot.nix), resolving to Linux `7.3.7` under the pinned `flake.lock` with full `cache.nixos.org` binary cache hits) applies uniformly to both NUN and GNOME.
- **Lanzaboote readiness**: [`modules/nixos/secure-boot.nix`](../modules/nixos/secure-boot.nix) integrates `lanzaboote` v1.2.0 and `sbctl`, kept `enable = false` until firmware key enrollment (see [`docs/runbooks/secure-boot.md`](runbooks/secure-boot.md)). Evaluation tests confirm Lanzaboote override readiness cleanly.
- **Backups**: Daily `btrbk` read-only snapshots of `/home` to `/.snapshots` (`snapshot_preserve_min = "2d"`, `snapshot_preserve = "14d 4w"`); `restic` CLI installed for encrypted off-device backups once external destination and secrets are supplied.
- **Automated desktop state sync (`NUN` only)**: [`tools/desktop-state-sync/`](../tools/desktop-state-sync) and [`modules/home/desktop/nun/state-sync.nix`](../modules/home/desktop/nun/state-sync.nix) maintain an isolated Git worktree on orphan branch `state/inspiron-7620` (`~/.local/state/nix-config-state/worktrees/inspiron-7620`). Initial restoration fetches public snapshots over anonymous HTTPS (`https://github.com/minhqng/nix-config.git`) before Noctalia starts, while subsequent automated GUI edits sanitize through a default-deny policy + `gitleaks`/path checks, validate against Noctalia/Luciole CLIs, commit locally, and fast-forward push over authenticated SSH (`git@github.com:minhqng/nix-config.git`). GNOME remains completely isolated from this mechanism.

## 7. Hardware & Peripherals

- **Platform**: Intel Core i7-12700H (`i915` Intel Iris Xe + `intel-media-driver`), AX211 Wi-Fi/BT (`powerOnBoot = false`), SOF audio over PipeWire/WirePlumber/RTKit, `power-profiles-daemon`, `upower`, `fwupd`.
- **32-bit subsystem audit**: Disabled `hardware.graphics.enable32Bit` and `services.pipewire.alsa.support32Bit` because no approved application requires host 32-bit GL/ALSA (Android Studio provides its own FHS 32-bit runtime libraries).
- **WebHID**: Systemd `70-uaccess.rules` already handles FIDO/smartcard/wallet/ADB/fastboot; [`modules/nixos/hardware/webhid.nix`](../modules/nixos/hardware/webhid.nix) adds a `70-webhid-uaccess.rules` active-seat `uaccess` rule for generic `hidraw` devices while excluding security tokens, smartcards, and hardware wallets.
- **Printing & scanning**: CUPS bound strictly to `localhost:631`, Avahi IPv4 `.local` mDNS discovery (`openFirewall = true`), `sane-airscan` for driverless scanning, and `system-config-printer` shared GUI.
