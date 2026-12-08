# Explicit user preferences kept independent of OS timezone and desktop shell styling.
{
  weatherLocation = {
    auto_locate = false;
    address = "Ho Chi Minh City, Vietnam";
  };

  terminal = {
    # Supported palette families from assets/theme/mineral-jade.nix:
    # "mineral-jade" (default) | "glacier" | "aurum-slate"
    palette = "mineral-jade";
    # Disabled by default to keep interactive shell startup latency minimal.
    welcome = false;
  };
}
