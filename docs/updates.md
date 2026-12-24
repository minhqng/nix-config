# Updates

The system follows **nixos-unstable** (rolling) and the **newest stable kernel**
(`linuxPackages_latest`). Inputs are updated by CI, not on the laptop: once a week a pull
request updates `flake.lock`, CI builds and tests it, and it reaches `main` only if every
check passes. Deploying stays manual: you pull `main`, build it and boot into it, and every
activation leaves the previous generation bootable.

## The weekly update (automatic)

`.github/workflows/update.yml` runs every Saturday at 09:00 (or from the Actions tab):

1. `nix flake update` on top of `main`, committed as `chore(flake): update inputs` with the
   changed inputs in the message.
2. The commit goes to the one branch `update/flake-lock` and its pull request. An open one
   is refreshed, never duplicated; if nothing changed upstream, an open update pull request
   is closed.
3. CI (`.github/workflows/ci.yml`) runs on that branch: evaluation, lint and secret scan, the
   complete system build and every flake check, the QEMU VM tests (`desktop`, `interaction`, `splash`)
   included, then the package diff (nvd) against `main`. The result and the diff are added to
   the pull request.
4. If everything passed, CI fast-forwards `main` to the tested commit. A fast-forward keeps
   the commit, so `main` holds exactly what was built and tested and the laptop builds the
   same store path. If `main` moved on in the meantime, the update is regenerated on top of
   it and tested again.

If CI fails, nothing is merged: the pull request shows the failed status, and a comment links
the run. The next update run replaces it with newer inputs, which often clears an upstream
breakage by itself.

- **Hold an update:** mark the pull request as a draft. CI still tests and reports, but does
  not merge.
- **Fix a breakage:** push the fix to `update/flake-lock`. The update workflow leaves a branch
  with anyone else's commits alone; CI runs on the pull request as usual and you merge it.
- **Update now:** Actions → *Update flake inputs* → *Run workflow*, or
  `gh workflow run update.yml`.

## Deploying (manual, on the laptop)

```sh
cd ~/nix-config
git pull --ff-only
nh os boot                 # builds main, shows the package diff, makes it the next boot entry
reboot
```

Never add `--update` (or run `nix flake update` here): inputs change only through the tested
pull request, so the laptop builds what CI built. `nh os switch` activates at once instead;
prefer `boot` + reboot when the kernel, systemd, greetd, niri or Dux Shell changed (the diff
shows it).

To confirm that the laptop built what CI tested, compare the new generation with the
*System* store path in the update pull request (or in the CI run's summary for that commit):

```sh
readlink /nix/var/nix/profiles/system   # after nh os boot
```

The same commit gives the same path. A different path means the working tree was not clean
(`nixos-version --configuration-revision` ends in `-dirty` once booted).

### Updating by hand

Prefer running the workflow (above): it tests before anything reaches `main`. Only when CI is
unavailable:

```sh
nix flake update                   # or one input: nix flake update nixpkgs
nix flake check                    # lint, fonts, policy, build, VM tests
nh os boot && reboot
git commit -am "chore(flake): update inputs" && git push
```

## CI

`.github/workflows/ci.yml` runs on every push to `main`, on pull requests and, dispatched by
the update workflow, on `update/flake-lock`:

| Job | What it does |
|---|---|
| Evaluate, lint, scan | `nix flake check --no-build`, the `lint` check, gitleaks over the whole history |
| Build system, run tests | The system closure, then `nix flake check` (every check, the KVM-accelerated VM tests too), then the nvd package diff against the base revision in the run summary |
| Report and merge the update | Update branch only: commit status and package diff on the pull request; fast-forwards `main` if everything passed |

- **Binary cache:** cache.nixos.org, the official cache (CI and laptop alike), serves about
  1700 of the system's ~2000 paths. CI builds the other ~300 itself in about three minutes:
  Lotus with its tests, the unfree vendor packages (VS Code, Zoom, Claude Code), glibc
  locales and the generated configuration. Until nixos-unstable ships Dux 2.2, the Dux suite
  copied into `pkgs/dux` (the Qt runtime and eight applications) is built the same way, on
  CI and on the laptop; its share of the run time has not been measured on CI yet.
  A private cache for them was tested and left out
  (2026-12-13). magic-nix-cache was throttled by GitHub's cache API within seconds by the
  closure's lookups. A whole-store snapshot (cache-nix-action) is larger than the 10 GB
  cache quota. A `file://` cache of just those paths is refused by Nix, which requires
  every path they reference to be in the cache as well. A pushed cache (Cachix, Attic)
  would also serve the laptop, but needs a service, a signing key and a filter keeping the
  unfree packages private; for three minutes a run, not worth it.
- Changes to Markdown files or `LICENSE` alone don't run CI. Neither do pull requests that
  change nothing but `flake.lock`; that filter keeps the update workflow's pull requests from
  queueing runs that wait for approval. Start CI for such a branch by hand:
  `gh workflow run ci.yml --ref <branch>`.
- Actions are pinned by commit. Dependabot proposes updates once a month, a week after each
  release; review and merge those by hand.

### How the update gets its CI (and the setting it needs)

The update workflow uses the repository's `GITHUB_TOKEN`; no personal token or app key is
stored. GitHub does not start workflows for events that token causes (a `pull_request` run
from it only waits for approval). The workflow therefore dispatches CI on the branch itself,
and CI reports a commit status, because the checks of a dispatched run don't appear on the
pull request.

It needs **Settings → Actions → General → Workflow permissions → "Allow GitHub Actions to
create and approve pull requests"** turned on, with the default permissions left on "Read".
Without it, opening the pull request fails (the run of 2026-12-12 did, after pushing its
branch). `main` has no branch protection; a rule that stopped the workflow token from moving
`main` would make the merge step fail visibly instead of merging.

## Reviewing what changes

The update pull request carries the package diff. Locally:

```sh
nh os boot --dry                                  # build and diff only
nvd diff /run/current-system result               # after `nix build .#nixosConfigurations.inspiron-7620.config.system.build.toplevel`
nix-diff /run/current-system result               # derivation-level detail
```

Things worth reading before rebooting: kernel version, niri, dux-shell, mesa, systemd,
and NixOS release notes for options used here (evaluation warnings are printed by the build).

## Rolling back

- **At boot:** systemd-boot lists the last 20 generations (hold Space during start-up).
  Choose an older one; nothing is lost. (Windows is started with F12 or from the Dux power menu, not from this
  menu.)
- **From a running system:** `sudo nixos-rebuild switch --rollback`, or
  `sudo /nix/var/nix/profiles/system-<N>-link/bin/switch-to-configuration switch`.
- **In Git:** each update is one commit on `main`. `git revert` it and push, then `nh os boot`,
  so the repository again describes the running system. A revert lasts until the next update
  run, which proposes the newest inputs again. To keep a broken release out until upstream
  fixes it, pin it (as for the kernel, below) or disable the workflow (Actions → *Update flake
  inputs* → *Disable workflow*).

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
- Firmware: `fwupdmgr refresh && fwupdmgr get-updates` (on AC power). This model's BIOS is
  not on LVFS; check Dell's support site for BIOS releases.
- Containers: Podman prunes unused images weekly. Docker does not, because that would start it
  (and its containers) at boot: `docker system prune` by hand.
