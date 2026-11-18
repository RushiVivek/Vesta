# /// script
# dependencies = ["pillow"]
# ///
"""Draws Spider-Man's window frames for the imgborders Hyprland plugin.

Each image is a 3x3 grid of square slices of size S: the corners are drawn
as they are, the edges are repeated along the window's sides. The plugin
sets the image INSET px into the window, so the window covers the centre
and the inner INSET px of every slice (left empty here), and the frame
sticks out S - INSET px. Every edge pattern repeats every S px.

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
SHADOW = (0, 0, 0, 140)


def window(s, inset):
    """The window's square in the image: (low, high) on both axes."""
    return s - inset, 2 * s + inset


def outside(x, y, s, inset):
    """How far (px) the point is outside the window; < 0 inside it."""
    lo, hi = window(s, inset)
    return max(lo - x, x - hi, lo - y, y - hi)


def draw(s, inset, colour_at):
    n = 3 * s * SUPER
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = img.load()
    for j in range(n):
        for i in range(n):
            c = colour_at((i + 0.5) / SUPER, (j + 0.5) / SUPER, s, inset)
            if c:
                px[i, j] = c
    img = img.resize((3 * s, 3 * s), Image.LANCZOS)
    # Scaling bleeds a faint edge inward; the window's own space stays empty.
    lo, hi = window(s, inset)
    img.paste((0, 0, 0, 0), (lo, lo, hi, hi))
    return img


def ink(x, y, s, inset):
    """A comic panel: black ink line, white page gutter, hard shadow down-right."""
    d = outside(x, y, s, inset)
    if 0 <= d < 5:
        return INK
    if 5 <= d < 9:
        return WHITE
    if d >= 9 and outside(x - 6, y - 6, s, inset) < 9:
        return SHADOW
    return None


def brush(x, y, s, inset):
    """A bold hand-inked stroke that swells and thins slowly along each side,
    outlined in white along its wobble so it reads on dark wallpapers as
    well as light ones."""
    d = outside(x, y, s, inset)
    lo, hi = window(s, inset)
    # Along the side: x on the top and bottom, y on the left and right.
    beside = max(lo - y, y - hi) >= max(lo - x, x - hi)
    t = x if beside else y
    # Three waves whose lengths all divide s, so the side still tiles.
    w = 7 + 2.2 * math.sin(2 * math.pi * t / s) + 0.9 * math.sin(2 * math.pi * t / (s / 2) + 1.3) \
        + 0.4 * math.sin(2 * math.pi * t / (s / 3) + 0.4)
    if 0 <= d < w:
        return INK
    if w <= d < w + 3:
        return WHITE
    return None


# name: (slice size, inset, drawing). Each sticks out s - inset px.
FRAMES = {"ink.png": (16, 0, ink), "brush.png": (48, 34, brush)}

if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
    for name, (s, inset, fn) in FRAMES.items():
        draw(s, inset, fn).save(out / name)
