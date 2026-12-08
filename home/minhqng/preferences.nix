# Explicit user preferences kept independent of OS timezone and GNOME shell settings.
{
  terminal = {
    # Supported palette families from assets/theme/mineral-jade.nix:
    # "mineral-jade" (default) | "glacier" | "aurum-slate"
    palette = "mineral-jade";
    # Disabled by default to keep interactive shell startup latency minimal.
    welcome = false;
  };
}
