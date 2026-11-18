#!/usr/bin/env bash
# The Spider-Man window frames (modes/spiderman/art/frames): committed PNGs
# are what frames.py draws, sized 3 slices square, with an empty centre
# (the window shows through) and something drawn around it.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fail() { echo "windowframes: FAIL: $1"; exit 1; }

dir=modes/spiderman/art/frames
[[ -f "$dir/frames.py" ]] || fail "frames.py missing"
log="$(uv run -q "$dir/frames.py" "$tmp" 2>&1)" || fail "frames.py failed: $log"

out="$(uv run -q --with pillow python -I - "$dir" "$tmp" <<'EOF' 2>&1
import sys
from PIL import Image
committed, fresh = sys.argv[1], sys.argv[2]
for name, s in (("ink.png", 16), ("brush.png", 14)):
    try:
        im = Image.open(f"{committed}/{name}").convert("RGBA")
    except FileNotFoundError:
        print(f"{name} not committed"); continue
    if im.size != (3 * s, 3 * s):
        print(f"{name} is {im.size}, want {3 * s}x{3 * s}")
    a = im.getchannel("A")
    if any(a.getpixel((x, y)) for x in range(s, 2 * s) for y in range(s, 2 * s)):
        print(f"{name} centre not transparent")
    if not a.getbbox():
        print(f"{name} draws nothing")
    if Image.open(f"{fresh}/{name}").convert("RGBA").tobytes() != im.tobytes():
        print(f"{name} differs from what frames.py draws")
EOF
)" || fail "check failed: $out"
[[ -z "$out" ]] || fail "$out"
