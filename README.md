# Personal Nix Infrastructure

**Isolated Desktops. Unified State. Reproducible Infrastructure.**

Personal NixOS and Home Manager configurations for reproducible workstations, isolated desktop environments, and resilient system operations.

## Overview

This repository manages personal computing infrastructure using declarative NixOS modules, pinned Flake dependencies, and controlled system deployments.

The project prioritizes reproducibility, configuration isolation, operational reliability, and recoverability.

## Hosts

| Host | Platform | Role |
|---|---|---|
| `inspiron-7620` | Dell Inspiron 16 Plus 7620 | Personal workstation |

## Architecture

- NixOS with native modular configuration.
- Flake-based dependency management.
- Btrfs storage with transparent compression.
- Independent Windows and NixOS EFI partitions.
- Shared persistent user and application state.
- Validated system generations and controlled updates.

## Roadmap

- [x] Bare-metal NixOS installation
- [x] Windows dual-boot validation
- [x] Storage optimization
- [x] Hardware baseline configuration
- [ ] Flake-based deployment validation
- [ ] NixOS unstable migration
- [ ] Home Manager integration
- [ ] Full Noctalia ecosystem
- [ ] GNOME non-inherited specialisation
- [ ] Secure Boot integration
- [ ] Backup and disaster recovery
- [ ] Continuous integration

## Deployment

System changes follow a controlled workflow:

**Build → Boot → Validate → Promote**

Configurations are deployed only after successful evaluation and build verification. Hardware-dependent changes require local acceptance testing.

## Security

Private credentials, recovery material, and mutable application state are excluded from this repository.

The configuration is intended for personal infrastructure and must be reviewed before deployment on other machines.

## Status

Under active development.
