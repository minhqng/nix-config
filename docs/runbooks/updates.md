# Updates & Maintenance Runbook

## 1. Coordinated vs. Independent Input Updates

Work on a short-lived update branch (`git checkout -b chore/update-inputs`) and never run unreviewed auto-upgrades on `main`.

- **Daily/Frequent AI Agent updates** (independent of system stability):
  ```bash
  nix flake update llm-agents nix-index-database
  ```
- **Coordinated Workstation Stack updates** (`noctalia`, `umbriel`, `luciole` share Cachix pins with `nixos-unstable`):
  ```bash
  nix flake update nixpkgs home-manager treefmt-nix lanzaboote noctalia umbriel luciole
  ```

## 2. Candidate Review Pipeline

```bash
git diff flake.lock
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620-nun.config.system.build.toplevel --no-update-lock-file --out-link result-nun
nix build .#nixosConfigurations.inspiron-7620-gnome.config.system.build.toplevel --no-update-lock-file --out-link result-gnome
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result-production
nvd diff /run/current-system ./result-production
```

If either desktop fails independently while an urgent security fix is needed, use `inspiron-7620-nun` or `inspiron-7620-gnome` as an emergency deployment target without replacing the combined production architecture in [`hosts/inspiron-7620/default.nix`](../../hosts/inspiron-7620/default.nix).

## 3. Generation Retention & Garbage Collection Policy

- **`configurationLimit` is not garbage collection**: `configurationLimit` limits bootloader menu entries on `/boot`; `/nix/var/nix/profiles/system-*` generations remain GC roots until explicitly expired.
- **Avoid blind `nix-collect-garbage -d`**: Always preserve the current booted generation, the latest known-good generation, at least one prior known-good fallback, and any active GNOME emergency baseline.
- Safe post-acceptance retention cleanup:
  ```bash
  sudo nix-env --delete-generations +5 --profile /nix/var/nix/profiles/system
  nix-collect-garbage
  ```
  Run `sudo nixos-rebuild boot --flake .#inspiron-7620 --no-update-lock-file` afterward to keep `/boot/loader/entries/` synchronized.
