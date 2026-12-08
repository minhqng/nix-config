# Updates & Maintenance Runbook

## 1. Targeted vs. Core Input Updates

Work on a short-lived update branch (`git checkout -b chore/update-inputs`) and never run unreviewed auto-upgrades on `main`.

- **Daily/Frequent AI Agent updates** (independent of system stability):
  ```bash
  nix flake update llm-agents nix-index-database
  ```
- **Core System & Kernel updates**:
  ```bash
  nix flake update nixpkgs home-manager treefmt-nix lanzaboote
  ```

## 2. Candidate Review Pipeline

```bash
git diff flake.lock
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result
nvd diff /run/current-system ./result
```

## 3. Generation Retention & Garbage Collection Policy

- **`configurationLimit` is not garbage collection**: `configurationLimit` limits bootloader menu entries on `/boot`; `/nix/var/nix/profiles/system-*` generations remain GC roots until explicitly expired.
- **Avoid blind `nix-collect-garbage -d`**: Always preserve the current booted generation and at least 2–3 prior known-good fallback generations.
- Safe post-acceptance retention cleanup:
  ```bash
  sudo nix-env --delete-generations +3 --profile /nix/var/nix/profiles/system
  nix-collect-garbage
  ```
  Run `sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file` afterward to keep `/boot/loader/entries/` synchronized.
