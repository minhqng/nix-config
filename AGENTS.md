# Agent rules

This repository configures a real, daily-used laptop that dual-boots Windows. Changes are
reviewed and activated by its owner.

## Never

- Activate a configuration (`nixos-rebuild switch|boot|test`, `nh os switch|boot`,
  `switch-to-configuration` other than `dry-activate`) without the owner's explicit approval
  for that change.
- Touch the Windows partitions (`nvme0n1p1`-`p4`, label `WIN_OS`) or their ESP, repartition,
  format, or run destructive disk commands (`mkfs`, `wipefs`, `dd`, `btrfs subvolume delete`
  on anything but a scratch target).
- Change Secure Boot, TPM or firmware settings, or enroll keys.
- Change `system.stateVersion` or `home.stateVersion` ("26.11").
- Commit secrets, credentials, `/etc/shadow` material, restic passwords or repository URLs
  with credentials, or font files. Proprietary fonts are imported per user at runtime only.
- Force-push, rewrite published history, or push without being asked.
- Invent NixOS or Home Manager options. Verify each one against the pinned sources (`nix eval`,
  `nix flake metadata` and the `source` paths of the inputs) or with MCP-NixOS (`.mcp.json`).

## Always

- Keep one owner per concern: Dux Shell owns notifications, the polkit and network agents,
  idle and lock; niri owns outputs; NixOS owns PAM, packages and services. Don't add a
  second daemon for something that already has an owner (see docs/architecture.md).
- Leave per-user mutable state mutable: Dux settings, VS Code settings and `zoomus.conf`
  are *seeded* once (modules/home/seed.nix), not linked read-only. Only the look is
  *managed* (merged back on activation); keep that list small.
- Colours come from modules/theme/mineral-jade.nix only; never hard-code a hex value in a
  module. New text colours must pass `checks.theme`.
- Comment the *why* of non-obvious settings, with upstream references where useful.
- Validate before handing over:

  ```sh
  nix fmt
  nix build .#checks.x86_64-linux.{lint,fonts,policy,tools,theme,toplevel}
  nix build .#checks.x86_64-linux.{desktop,interaction} -L     # VM tests (KVM); after a change to boot.nix or pkgs/boot-splash also splash
  nix develop -c gitleaks git --redact .
  ```

- Separate what was verified (build, VM test) from what needs the real hardware
  (docs/validation.md, "Hardware checklist").

## Conventions

- Modules are plain functions of their arguments, grouped by concern. `hosts/` holds machine
  facts only.
- Local packages live in `pkgs/`; the tools among them are exposed as `pkgs.workstation.*` through
  the overlay. An override that brings a newer version must retire itself once nixpkgs catches up
  (see pkgs/fcitx5-lotus.nix); one that adds a patch must fail the build when the patch no longer
  fits (see pkgs/ghostty).
- Unfree packages are allowed by name in modules/nixos/core/nixpkgs.nix.
- `flake.lock` moves through the weekly update pull request, which CI tests and merges
  (docs/updates.md). Don't bundle input updates with other changes.
- Commits: Conventional Commits (`feat(desktop): …`, `fix(fonts): …`).
