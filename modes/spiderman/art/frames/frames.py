# /// script
# dependencies = ["pillow"]
# ///
"""Draws Spider-Man's window frames for the imgborders Hyprland plugin.

Each image is a 3x3 grid of square slices of size S: the corners are drawn
as they are, the edges are repeated along the window's sides, and the
centre is where the window sits (left empty). So every edge pattern here
repeats every S pixels.

    uv run modes/spiderman/art/frames/frames.py [outdir]

writes ink.png and brush.png (default: next to this file). Original art.
"""
import math
import sys
from pathlib import Path

from PIL import Image

SUPER = 4  # drawn this many times larger, then scaled down (smooth edges)

INK = (11, 11, 15, 255)
WHITE = (242, 242, 242, 255)
BLUE = (28, 63, 148, 255)
SHADOW = (0, 0, 0, 140)


def outside(x, y, s):
    """How far (px) the point is outside the window (the centre slice)."""
    return max(s - x, x - 2 * s, s - y, y - 2 * s)


def draw(s, colour_at):
    n = 3 * s * SUPER
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = img.load()
    for j in range(n):
        for i in range(n):
            c = colour_at((i + 0.5) / SUPER, (j + 0.5) / SUPER, s)
            if c:
                px[i, j] = c
    img = img.resize((3 * s, 3 * s), Image.LANCZOS)
    # Scaling bleeds a faint edge inward; the window's own space stays empty.
    img.paste((0, 0, 0, 0), (s, s, 2 * s, 2 * s))
    return img


def ink(x, y, s):
    """A comic panel: black ink line, white page gutter, hard shadow down-right."""
    d = outside(x, y, s)
    if 0 <= d < 5:
        return INK
    if 5 <= d < 9:
        return WHITE
    if d >= 9 and outside(x - 6, y - 6, s) < 9:
        return SHADOW
    return None


def brush(x, y, s):
    """A hand-inked line that swells and thins, a broken second line outside
    it, and a thin white edge on the dashes so it reads on dark wallpapers."""
    d = outside(x, y, s)
    t = x + y
    w = 4 + 1.1 * math.sin(2 * math.pi * t / (s / 2)) + 0.5 * math.sin(2 * math.pi * t / (s / 3))
    dash = (t % (s / 2)) < 0.7 * s / 2
    if 0 <= d < w:
        return INK
    if w <= d < w + 1.5:
        return BLUE
    if dash and 8 <= d < 10:
        return INK
    if dash and 10 <= d < 11.5:
        return WHITE
    return None


FRAMES = {"ink.png": (16, ink), "brush.png": (14, brush)}

if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
    for name, (s, fn) in FRAMES.items():
        draw(s, fn).save(out / name)
