# Repository Engineering Guidelines

## Purpose

This repository manages personal NixOS infrastructure with an emphasis on reproducibility, configuration isolation, operational reliability, and recoverability.

## Architecture

- Prefer native NixOS modules over unnecessary abstraction frameworks.
- Keep hardware identity, host composition, reusable modules, and user configuration separate.
- Maintain one shared user identity and persistent home directory across desktop configurations.
- Preserve isolation between desktop-specific services, display managers, compositors, and portals.
- Introduce dependencies only when they provide a clear operational benefit.
- Avoid duplicated service ownership and overlapping configuration mechanisms.

## Dependency Management

- Treat `flake.lock` as the authoritative dependency graph.
- Use targeted input updates.
- Never modify lockfile hashes manually.
- Verify module options against the pinned upstream revision.
- Preserve upstream dependency graphs when required for binary cache compatibility.
- Do not change `system.stateVersion` or `home.stateVersion` as part of routine upgrades.

## Development Workflow

1. Inspect existing configuration before making changes.
2. Make focused, reviewable changes.
3. Run repository formatting and validation.
4. Build affected system configurations.
5. Report actual results and unresolved issues.
6. Require local runtime validation before production promotion.

Standard commands:

```bash
nix fmt -- --fail-on-change
nix flake check --no-build --no-update-lock-file
nix flake check --no-update-lock-file
nix build .#nixosConfigurations.inspiron-7620-nun.config.system.build.toplevel --no-update-lock-file --out-link result-nun
nix build .#nixosConfigurations.inspiron-7620-gnome.config.system.build.toplevel --no-update-lock-file --out-link result-gnome
nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel --no-update-lock-file --out-link result-production
```

## Deployment Safety

- Do not activate system configurations without explicit user approval.
- Do not perform destructive disk operations.
- Do not format or modify existing Windows partitions.
- Do not modify Secure Boot keys, TPM state, or firmware settings without explicit authorization.
- Do not delete known-good system generations during migrations.
- Prefer controlled boot deployments over live desktop-stack transitions.

## Security

- Never commit plaintext credentials, private keys, recovery keys, authentication tokens, browser profiles, or unreviewed diagnostic logs.
- Do not place plaintext secrets in Nix expressions or derivations.
- Treat the repository and its Git history as public information.
- Never weaken security controls merely to resolve an implementation problem.

## Code Quality

- Follow the repository formatter.
- Use descriptive names and explicit ownership boundaries.
- Keep comments focused on architectural intent and non-obvious decisions.
- Avoid speculative optimizations and unsupported compatibility workarounds.
- Do not introduce empty architectural scaffolding without a concrete implementation requirement.

## Git Policy

- Use focused commits with descriptive messages.
- Do not force-push or rewrite published history without authorization.
- Keep production deployments traceable to clean Git revisions.
- Distinguish source tags from retained bootable system generations.

## Verification and Reporting

Clearly distinguish:

- Planned functionality
- Implemented functionality
- Successful evaluation
- Successful builds
- Runtime-tested functionality
- Known limitations and remaining risks

Never claim successful deployment or hardware validation without evidence.
