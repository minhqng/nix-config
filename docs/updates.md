# Updates

The system follows **nixos-unstable** (rolling) and the **newest stable kernel**
(`linuxPackages_latest`). Nothing updates by itself: every update is a lock-file change you
review, build and activate, and every activation leaves the previous generation bootable.

## Routine (weekly or as needed)

```sh
cd ~/nix-config
nix flake update                       # or the weekly CI pull request (below)
nix flake check                        # lint, fonts, policy, build, desktop VM test
nh os boot                             # builds, shows the package diff (nvd), next boot entry
reboot
```

`nh os switch` activates immediately instead; prefer `boot` + reboot when the kernel, systemd,
greetd, niri or Dux Shell changed (the diff shows it).

Commit the lock file once the new generation works:

```sh
git commit -am "chore(flake): update inputs"
```

Update one input only: `nix flake update nixpkgs` (or `home-manager`, `nix-index-database`).

## Weekly update pull request

`.github/workflows/update.yml` runs every Saturday (or on demand from the Actions tab): it
updates `flake.lock`, evaluates the system and opens a pull request with the list of
changed inputs. Pull requests opened by GitHub Actions do not trigger other workflows, so
build and check locally:

```sh
git fetch origin && git switch update/flake-lock-YYYY-MM-DD
nix flake check && nh os boot
```

Merge after the new generation has proven itself.

## Reviewing what changes

```sh
nh os boot --dry                                  # build and diff only
nvd diff /run/current-system result               # after `nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel`
nix-diff /run/current-system result               # derivation-level detail
```

Things worth reading before rebooting: kernel version, niri, dux-shell, mesa, systemd,
and NixOS release notes for options used here (evaluation warnings are printed by the build).

## Rolling back

- **At boot:** systemd-boot lists the last 20 generations (press Space during start-up).
  Choose an older one; nothing is lost. (Windows is started with F12 or from the Dux power menu, not from this
  menu.)
- **From a running system:** `sudo nixos-rebuild switch --rollback`, or
  `sudo /nix/var/nix/profiles/system-<N>-link/bin/switch-to-configuration switch`.
- **In Git:** `git revert` the offending commit (or check out the previous `flake.lock`) and
  rebuild, so the repository again describes the running system.

## Kernel regressions

`linuxPackages_latest` moves to each new stable series. If a release breaks something
(suspend, i915, audio, Wi-Fi):

1. Boot the previous generation.
2. Pin the last good series in `modules/nixos/core/boot.nix`, e.g.
   `boot.kernelPackages = pkgs.linuxPackages_6_NN;`, with a comment naming the issue.
3. Remove the pin once fixed.

## Housekeeping

- Garbage collection runs weekly and deletes generations older than 30 days
  (`nix.gc`); the store is deduplicated automatically. Boot entries are capped at 20.
- `nh clean all --keep 10` cleans up interactively.
- Firmware: `fwupdmgr refresh && fwupdmgr get-updates` (BIOS updates on AC power).
- Containers: Docker and Podman prune unused images weekly.
