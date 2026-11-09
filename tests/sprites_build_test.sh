#!/usr/bin/env bash
# modes/spiderman/sprites/build.py against fake sprite folders it draws itself
# (no game art in the repo).
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fail() { echo "sprites_build: FAIL: $1"; exit 1; }

# A fake Cosmic Invasion folder: every frame the cosmic pack names, as a
# 64x64 red-and-blue figure, in two skins.
src="$tmp/pics/Fake Marvel Cosmic Invasion/x/Spider-Man"
frames="$(python3 -c 'import json; p = json.load(open("modes/spiderman/sprites/packs.json"))["cosmic"]["roles"]; print(" ".join(sorted({n for v in p.values() for n in (v if isinstance(v, list) else [v])})))')"
# The second skin is a black-and-white recolour (like Black Suit): same
# shapes, no red or blue, so it must take its crop and hand from Default.
for skin in "01 [Default]" "02 [Red]" "00 [Placeholder]"; do
    mkdir -p "$src/$skin"
    if [[ "$skin" == "02 [Red]" ]]; then top='#101010' body='#f0f0f0'; else top='#e02020' body='#2040e0'; fi
    for f in $frames; do
        magick -size 64x64 xc:none -fill "$top" -draw 'rectangle 28,10 36,24' -fill "$body" -draw 'rectangle 24,25 40,60' "$src/$skin/$f.png"
    done
done
magick -size 64x32 xc:none -fill white -draw 'rectangle 0,14 63,17' "$src/Web.png"
magick -size 64x32 xc:none -fill white -draw 'circle 32,16 32,26' "$src/Webtip.png"
for i in 0 1 2 3 4 5 6; do cp "$src/Webtip.png" "$src/Webtipend_0$i.png"; done

out="$tmp/out"
log="$(uv run modes/spiderman/sprites/build.py --pictures "$tmp/pics" --out "$out" 2>&1)" || fail "builder failed: $log"
grep -qi "luka" <<<"$log" || fail "no message about the missing luka sheet: $log"
python3 - "$out" <<'PY' || fail "outputs"
import json, os, sys
out = sys.argv[1]
idx = json.load(open(f"{out}/index.json"))
packs = {p["id"]: p for p in idx["packs"]}
assert list(packs) == ["cosmic"], packs
skins = [s["id"] for s in packs["cosmic"]["skins"]]
assert skins == ["default", "red"], skins
f = json.load(open(f"{out}/cosmic/default/frames.json"))
assert len(f["roles"]["run"]) == 8, f["roles"]
assert isinstance(f["frames"]["Webswing"]["hx"], int), f["frames"]["Webswing"]
assert f["rotate"] is True
assert os.path.exists(f"{out}/cosmic/red/Sprint_00.png")
assert os.path.exists(f"{out}/cosmic/red/web.png")
assert f["tip"] and len(f["tipEnd"]) == 7
r = json.load(open(f"{out}/cosmic/red/frames.json"))
assert r["frames"] == f["frames"], (r["frames"]["Webswing"], f["frames"]["Webswing"])
assert f["frames"]["Webswing"] == {"w": 17, "h": 51, "hx": 4, "hy": 0}, f["frames"]["Webswing"]
PY

uv run modes/spiderman/sprites/build.py --pictures "$tmp/empty" --out "$tmp/out2" >/dev/null 2>&1 && fail "no sources should fail"
echo "sprites_build: ok"
