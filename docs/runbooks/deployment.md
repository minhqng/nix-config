# Controlled Deployment & Promotion Runbook

## 1. Pre-Deployment Verification

Run only non-destructive validation and inspect the repository revision before authorizing deployment:

```bash
git status --short --branch
git rev-parse HEAD
git diff main -- flake.lock
nix fmt -- --fail-on-change
nix flake check --no-update-lock-file
```

Confirm known-good generations remain intact on `/boot/loader/entries/` and `/nix/var/nix/profiles/system`.

## 2. Controlled Boot Deployment (Requires Explicit User Authorization)

Prefer `nixos-rebuild boot` over live `switch` so display-manager (`gdm` -> `greetd`), compositor (`mutter` -> `umbriel`), portal, and input-method changes take effect cleanly from boot without disrupting the active graphical session:

```bash
sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file
```

Verify the new generation and GNOME specialisation entries exist:

```bash
sudo bootctl list
```

Reboot cleanly (`systemctl reboot`), then verify:
1. Default **NUN** entry boots into Noctalia Greeter -> Umbriel + Noctalia + Luciole.
2. Reboot again, pick the **GNOME** specialisation entry in `systemd-boot`, and verify GDM -> GNOME Shell + `fcitx5-lotus-server@minhqng`.
3. Reboot again, verify **Windows Boot Manager** remains bootable.

Compare candidate and active system packages before or after reboot using `nvd diff /run/current-system ./result-production`.

## 3. Post-Acceptance Promotion to `main`

Only after completing [`tests/acceptance.md`](../../tests/acceptance.md):

1. Verify `boot.loader.systemd-boot.configurationLimit` stays at `10` in [`modules/nixos/boot.nix`](../../modules/nixos/boot.nix) while known-good recovery generations (including `Gen 10`) remain directly selectable in `systemd-boot`.
2. Re-evaluate, build all three targets (`inspiron-7620-nun`, `inspiron-7620-gnome`, `inspiron-7620`), fast-forward promote the validated branch into `main`, tag the accepted release, and push.
3. Keep at least 2–3 known-good system generations retained before any future garbage collection.
