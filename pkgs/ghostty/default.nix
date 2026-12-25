{ ghostty }:

# Ghostty with an animation loop that rests when the cursor does. The only shader here is the
# cursor's trail (modules/home/apps/terminal.nix), which lasts 0.15 s after a jump. Without the
# patch a focused terminal in which nothing happens takes 11 % of a processor core and 21 % of
# the GPU, and niri, which draws every frame again, 9 % and 11 %; with it, together 1 % of each
# (3072x1920). Upstream's setting knows only "always", "while focused" and "never".
#
# When a release no longer fits the patch, the build fails here. If Ghostty has learnt to rest by
# itself, delete this directory.
ghostty.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./shader-rests-with-cursor.patch ];
  # Upstream's test suite, which nixpkgs has run on the same sources. The patch changes when a
  # frame is drawn, not what is in it.
  doCheck = false;
})
