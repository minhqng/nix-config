{ pkgs }:

# Legibility of the Mineral Jade palette (WCAG 2.x contrast ratios). Text roles need AA
# (4.5:1), body text AAA (7:1); hairlines and hover fills are decorative and only need to
# be distinguishable from the surface. Failing values print with their ratio.
let
  palette = pkgs.writeText "mineral-jade.json" (
    builtins.toJSON (import ../modules/theme/mineral-jade.nix)
  );
in
pkgs.runCommand "theme-contrast"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    python3 -I - ${palette} <<'EOF'
    import json, sys

    p = json.load(open(sys.argv[1]))

    def lum(hex_):
        def ch(c):
            c = int(c, 16) / 255
            return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
        r, g, b = (ch(hex_[i:i + 2]) for i in (1, 3, 5))
        return 0.2126 * r + 0.7152 * g + 0.0722 * b

    def ratio(a, b):
        la, lb = sorted((lum(a), lum(b)), reverse=True)
        return (la + 0.05) / (lb + 0.05)

    failures = []

    def need(label, fg, bg, minimum):
        r = ratio(fg, bg)
        status = "ok " if r >= minimum else "FAIL"
        print(f"{status} {r:5.2f} >= {minimum:<4} {label} ({fg} on {bg})")
        if r < minimum:
            failures.append(label)

    for mode in ("dark", "light"):
        c = p[mode]
        for surface in ("background", "backgroundAlt", "elevated"):
            need(f"{mode} text on {surface}", c["text"], c[surface], 7)
            need(f"{mode} secondary text on {surface}", c["textSecondary"], c[surface], 4.5)
        need(f"{mode} muted text", c["textMuted"], c["background"], 4.5)
        need(f"{mode} text on hover", c["text"], c["hover"], 4.5)
        for accent in ("jade", "sage", "champagne", "error", "info", "amethyst", "celadon"):
            need(f"{mode} {accent} as text", c[accent], c["background"], 4.5)
        need(f"{mode} text on jade", c["onAccent"], c["jade"], 4.5)
        need(f"{mode} text on jade container", c["onJadeContainer"], c["jadeContainer"], 7)
        need(f"{mode} text on champagne container", c["onChampagneContainer"], c["champagneContainer"], 7)
        need(f"{mode} text on error container", c["onErrorContainer"], c["errorContainer"], 7)
        need(f"{mode} outline visible", c["outline"], c["background"], 1.3)
        need(f"{mode} strong outline (non-text, WCAG 1.4.11)", c["outlineStrong"], c["background"], 3)

        ansi = p["ansi"][mode]
        # Colours used as foreground text: 1-6 and 9-14, plus the muted 8.
        for i in list(range(1, 7)) + list(range(8, 15)):
            need(f"{mode} ansi {i}", ansi[i], c["background"], 4.5)
        # The terminal's "text-like" ends of the palette (white in dark, black in light).
        need(f"{mode} ansi 15", ansi[15], c["background"], 7)

    # Starship segments carry dark text on light accents (dark identity).
    d = p["dark"]
    for segment in ("jade", "sage", "champagne", "celadon", "info", "textMuted"):
        need(f"prompt text on {segment}", d["onAccent"], d[segment], 4.5)

    if failures:
        print(f"{len(failures)} contrast failure(s)", file=sys.stderr)
        sys.exit(1)
    EOF
    touch $out
  ''
