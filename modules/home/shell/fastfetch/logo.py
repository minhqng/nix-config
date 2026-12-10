"""The NixOS logomark as a carved, faceted jade gem with a champagne inlay.

Each of the six lambdas becomes a roof of planar facets: its height is the distance to
its own outline, so every edge gets one facet and opposite facets meet along a spine.
The facets are lit from the top left; the logo's two alternating blues become a pale and
a deep jade, a faint mottling gives the stone some life, a hairline of champagne runs
along each spine (gold inlay, as in carved jade) and warm glints sit where facets catch
the light. A soft jade halo lifts it off translucent terminal backgrounds.

The canvas has the proportions of <columns> x <rows> terminal cells, so the terminal can
stretch it onto exactly that area without distortion.

Usage: logo.py <logomark.svg> <palette.json> <out.png> <columns> <rows> <cell aspect>
  palette.json: the Mineral Jade dark palette (jade, onJadeContainer, champagne,
  onChampagneContainer, ...), as hex strings.
"""
import colorsys
import json
import re
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

svg_path, palette_path, out_path = sys.argv[1:4]
columns, rows, cell_aspect = int(sys.argv[4]), int(sys.argv[5]), float(sys.argv[6])

PX_PER_ROW = 48      # output resolution: rows * 48 pixels high
SUPERSAMPLE = 2
FILL = 0.86          # share of the canvas the lambdas span (the rest holds the halo)
SLOPE = 1.15         # facet steepness (tan of the facet angle)
LIGHT = np.array([-0.55, -0.72, 0.85])  # towards the light: top left, in front

palette = json.load(open(palette_path))


def rgb(hex_colour):
    return np.array([int(hex_colour[i:i + 2], 16) for i in (1, 3, 5)], dtype=float) / 255


def jade(saturation, value):
    """A tone of the palette's jade hue."""
    hue = colorsys.rgb_to_hsv(*rgb(palette["jade"]))[0]
    return np.array(colorsys.hsv_to_rgb(hue, saturation, value))


def ramp(t, stops):
    """Shadow → mid → lit, piecewise linear in t (0..1)."""
    t = np.clip(t, 0, 1)[..., None]
    a, b, c = stops
    return np.where(t < 0.5, a + (b - a) * (t * 2), b + (c - b) * (t * 2 - 1))


# The two stones (shadow, mid, lit as saturation/value of the jade hue).
PALE = [jade(0.54, 0.40), jade(0.32, 0.72), jade(0.12, 0.92)]
DEEP = [jade(0.58, 0.26), jade(0.57, 0.42), jade(0.34, 0.66)]
GOLD = [rgb(palette["champagne"]) * 0.64, rgb(palette["champagne"]), rgb(palette["onChampagneContainer"])]
GLINT = rgb(palette["onChampagneContainer"])
DEPTH = rgb(palette["onJadeContainer"])
HALO = rgb(palette["jade"])

# Geometry: six <polygon> lambdas; the logo's lighter blue marks the pale stones.
svg = open(svg_path).read()
polygons = re.findall(r'<polygon fill="(#[0-9a-fA-F]{6})" points="([^"]+)"', svg)
if len(polygons) != 6:
    sys.exit(f"expected 6 lambdas in {svg_path}, found {len(polygons)}")
fills = sorted({f.lower() for f, _ in polygons}, key=lambda f: sum(rgb(f)))
# Fit the lambdas themselves (the SVG's viewBox has generous padding).
coords = np.array([float(v) for _, pts in polygons for v in pts.split()]).reshape(-1, 2)
(x0, y0), (x1, y1) = coords.min(axis=0), coords.max(axis=0)

H = rows * PX_PER_ROW * SUPERSAMPLE
W = int(round(H * columns / (rows * cell_aspect)))
scale = min(H * FILL / (y1 - y0), W * FILL / (x1 - x0))
ox = W / 2 - (x0 + x1) / 2 * scale
oy = H / 2 - (y0 + y1) / 2 * scale

height = np.zeros((H, W))
pale = np.zeros((H, W))
alpha = np.zeros((H, W))
for fill, points in polygons:
    p = [float(v) for v in points.split()]
    outline = [(p[i] * scale + ox, p[i + 1] * scale + oy) for i in range(0, len(p), 2)]
    mask_img = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask_img).polygon(outline, fill=255)
    mask = np.asarray(mask_img) > 127
    height += ndimage.distance_transform_edt(mask)
    pale[mask] = float(fill.lower() == fills[-1])
    alpha[mask] = 1.0

# Facet normals and light (Lambert + Blinn-Phong).
smooth = ndimage.gaussian_filter(height, 0.8 * SUPERSAMPLE)
gy, gx = np.gradient(smooth)
normal = np.dstack([-gx * SLOPE, -gy * SLOPE, np.ones_like(smooth)])
normal /= np.linalg.norm(normal, axis=2, keepdims=True)
light = LIGHT / np.linalg.norm(LIGHT)
half = (light + [0, 0, 1]) / np.linalg.norm(light + [0, 0, 1])
diffuse = np.clip(normal @ light, 0, 1)
specular = np.clip(normal @ half, 0, 1) ** 60

colour = ramp(diffuse, DEEP) + (ramp(diffuse, PALE) - ramp(diffuse, DEEP)) * pale[..., None]

# Mottling: low-frequency value noise, ±5% brightness (fixed seed: reproducible).
rng = np.random.default_rng(7)
mottle = np.zeros((H, W))
for cells, weight in ((6, 0.55), (14, 0.28), (34, 0.17)):
    grid = rng.random((cells, int(cells * W / H) + 2))
    mottle += weight * ndimage.zoom(grid, (H / grid.shape[0], W / grid.shape[1]), order=3)[:H, :W]
colour *= (1 + 0.10 * (mottle - 0.5))[..., None]

# Thick stone reads lighter: light pools towards the spines.
colour += (DEPTH - colour) * (0.18 * height / height.max())[..., None]

# Champagne inlay along the spines, where opposite facets meet (the slope vanishes).
slope = np.hypot(*np.gradient(ndimage.gaussian_filter(height, 1.6 * SUPERSAMPLE)))
spine = np.clip((0.5 - slope) / 0.3, 0, 1) * (height > 3 * SUPERSAMPLE)
spine = ndimage.gaussian_filter(spine, 0.7 * SUPERSAMPLE)
colour += (ramp(diffuse, GOLD) - colour) * spine[..., None]

colour += (GLINT - colour) * (0.75 * specular)[..., None]
colour = np.clip(colour, 0, 1)

# Halo, composited under the stone.
halo = ndimage.gaussian_filter(alpha, H * 0.035) * 0.22
out_alpha = alpha + halo * (1 - alpha)
premultiplied = colour * alpha[..., None] + HALO * (halo * (1 - alpha))[..., None]
straight = premultiplied / np.maximum(out_alpha, 1e-6)[..., None]

image = Image.fromarray((np.dstack([straight, out_alpha]) * 255 + 0.5).astype(np.uint8), "RGBA")
image = image.convert("RGBa").resize((W // SUPERSAMPLE, H // SUPERSAMPLE), Image.LANCZOS).convert("RGBA")
image.save(out_path, optimize=True)
