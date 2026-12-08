# Controlled Deployment & Promotion Runbook

## 1. Pre-Deployment Verification

Run only non-destructive validation and inspect the repository revision before authorizing deployment:

```bash
git status --short --branch
git rev-parse HEAD
git diff main -- flake.lock
nix fmt -- --fail-on-change
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result
```

Confirm known-good generations remain intact on `/boot/loader/entries/` and `/nix/var/nix/profiles/system`.

## 2. Controlled Boot Deployment (Requires Explicit User Authorization)

Prefer `nixos-rebuild boot` over live `switch` whenever display-manager, compositor, portal, kernel, or input-method stack changes occur so transitions take effect cleanly from boot without disrupting the active graphical session:

```bash
sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file
```

Verify the staged generation entry exists:

```bash
sudo bootctl list
```

Compare candidate and active system packages before or after reboot using `nvd diff /run/current-system ./result`.

Reboot cleanly (`systemctl reboot`), then verify:
1. Default NixOS entry boots cleanly into GDM (`display-manager.service`) -> GNOME Shell (`wayland-0`) with `fcitx5-lotus-server@minhqng.service`.
2. **Windows Boot Manager** remains intact and bootable.

## 3. Post-Acceptance Promotion & Cleanup

Only after completing [`tests/acceptance.md`](../../tests/acceptance.md):

1. Verify `boot.loader.systemd-boot.configurationLimit` remains at `10` in [`modules/nixos/boot.nix`](../../modules/nixos/boot.nix).
2. Clean obsolete pre-migration generations only with explicit approval while retaining safe rollback entries.
3. Fast-forward promote the validated branch into `main`, tag the accepted release if desired, and push.
