{ lib, claude-code }:

# Claude Code ships several releases a week; nixos-unstable lags behind them by days (its
# bumps wait for nixpkgs review and then for Hydra). This keeps the nixpkgs package and only
# swaps in a newer release manifest: the version and the SHA-256 of each platform's binary,
# exactly as Anthropic publishes them. Refresh it the way nixpkgs' update.sh does:
#
#   base=https://downloads.claude.ai/claude-code-releases
#   curl -fsSL "$base/$(curl -fsSL "$base/latest")/manifest.zst.json" \
#     -o pkgs/claude-code/manifest.zst.json
#
# Self-retiring: as soon as nixpkgs ships this version or newer, its package is used.
let
  manifest = lib.importJSON ./manifest.zst.json;
in
if lib.versionAtLeast claude-code.version manifest.version then
  claude-code
else
  claude-code.override { inherit manifest; }
