"""Writes one XCursor file from PNGs, one per size (no xcursorgen needed).

usage: xcursor.py OUT HOTX HOTY ARTBOARD SIZE:PNG...
The hotspot is on the ARTBOARD-sized drawing and scaled to each size.
"""
import struct
import sys

from PIL import Image

out, hx, hy, board = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4])
images = []
for arg in sys.argv[5:]:
    size, png = arg.split(":", 1)
    im = Image.open(png).convert("RGBA")
    px = bytearray()
    raw = im.tobytes()
    for i in range(0, len(raw), 4):
        r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
        # XCursor wants premultiplied ARGB, little-endian.
        px += struct.pack("<I", (a << 24) | (r * a // 255 << 16) | (g * a // 255 << 8) | (b * a // 255))
    s = int(size)
    hot = (min(im.width - 1, round(hx * s / board)), min(im.height - 1, round(hy * s / board)))
    images.append((s, im.width, im.height, hot, bytes(px)))

IMAGE = 0xFFFD0002
header = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(images))
pos = 16 + 12 * len(images)
toc, chunks = b"", b""
for s, w, h, (x, y), px in images:
    toc += struct.pack("<III", IMAGE, s, pos)
    chunk = struct.pack("<IIIIIIIII", 36, IMAGE, s, 1, w, h, x, y, 0) + px
    chunks += chunk
    pos += len(chunk)
with open(out, "wb") as f:
    f.write(header + toc + chunks)
