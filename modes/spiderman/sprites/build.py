# /// script
# dependencies = ["pillow"]
# ///
"""Turns the sprite sheets you downloaded into the swing's figures.

The art is the games' and the sheet authors', so it never goes in the repo:
this reads it from your Pictures folder and writes ready frames to
${XDG_DATA_HOME:-~/.local/share}/vesta/sprites/<pack>/<skin>/, with
frames.json (each frame's size, raised-hand point and top end of its web
stub, which frame does what) and an index.json listing the packs and skins
Vesta can offer.
What each pack is made of: packs.json, next to this file.

    uv run modes/spiderman/sprites/build.py [--pictures DIR] [--out DIR]
"""
import argparse
import colorsys
import json
import os
import re
import shutil
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent


def sat(c):
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)[1]


def top_x(im):
    """The x of a frame's topmost visible pixel (leftmost on ties): where a
    hanging figure's web stub ends."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                return x
    return im.width // 2


def figure(im):
    """Crops a frame to the figure (its strongly coloured pixels, +2 px) and
    drops loose pale pixels away from the body (bits of webs and lettering
    from neighbouring sprites). Returns the frame, the raised hand (the
    topmost red pixel) and the topmost visible pixel's x."""
    im = im.convert("RGBA")
    px = im.load()
    W, H = im.size
    pts = [(x, y) for y in range(H) for x in range(W)
           if px[x, y][3] and sat(px[x, y]) > 0.45 and max(px[x, y][:3]) > 70]
    if not pts:
        return im, (W // 2, 0), top_x(im)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x0, y0 = max(0, min(xs) - 2), max(0, min(ys) - 2)
    x1, y1 = min(W, max(xs) + 3), min(H, max(ys) + 3)
    f = im.crop((x0, y0, x1, y1))
    fp = f.load()
    for y in range(f.height):
        for x in range(f.width):
            c = fp[x, y]
            if c[3] and sat(c) < 0.25 and max(c[:3]) > 90:
                near = any(0 <= x + dx < f.width and 0 <= y + dy < f.height
                           and fp[x + dx, y + dy][3] and sat(fp[x + dx, y + dy]) > 0.45
                           for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2))
                if not near:
                    fp[x, y] = (0, 0, 0, 0)
    reds = [(x - x0, y - y0) for (x, y) in pts if px[x, y][0] > 150 and px[x, y][2] < 130]
    hand = min(reds, key=lambda p: (p[1], p[0])) if reds else (f.width // 2, 0)
    return f, hand, top_x(f)


def measure(im):
    """For a game's separate frames (clean, transparent): the box of its
    visible pixels, the raised hand (the topmost red pixel in it) and the
    topmost visible pixel's x, both relative to the box."""
    im = im.convert("RGBA")
    box = im.getbbox() or (0, 0, im.width, im.height)
    px = im.load()
    reds = [(x - box[0], y - box[1]) for y in range(box[1], box[3]) for x in range(box[0], box[2])
            if px[x, y][3] and px[x, y][0] > 150 and px[x, y][2] < 130 and sat(px[x, y]) > 0.45]
    hand = min(reds, key=lambda p: (p[1], p[0])) if reds else ((box[2] - box[0]) // 2, 0)
    return box, hand, top_x(im.crop(box))


def cut_row(sheet, box, bg, tol=6):
    """A row of a sheet as separate frames, split at empty columns."""
    im = sheet.crop(tuple(box)).convert("RGBA")
    px = im.load()
    W, H = im.size
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if abs(r - bg[0]) < tol and abs(g - bg[1]) < tol and abs(b - bg[2]) < tol:
                px[x, y] = (0, 0, 0, 0)
    cols = [any(px[x, y][3] for y in range(H)) for x in range(W)]
    frames, x = [], 0
    while x < W:
        if not cols[x]:
            x += 1
            continue
        s = x
        while x < W and any(cols[x:x + 5]):
            x += 1
        f = im.crop((s, 0, x, H))
        frames.append(f.crop(f.getbbox()))
    return frames


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def write_skin(out, pack, frames_src, web_img, tip_imgs, measured=None, extras=None):
    """frames_src: name -> Image. Writes the frames, web.png, the splat
    images, the set's projectile and burst (`extras`: name -> Image, copied
    as they are; none when the set has no such art) and frames.json into
    `out`. `measured` (name -> (box, hand, top x)) cuts
    every frame the same way, so recoloured skins match Default exactly;
    without it each frame is cropped to its figure."""
    out.mkdir(parents=True, exist_ok=True)
    roles = pack["roles"]
    names = [n for v in roles.values() for n in (v if isinstance(v, list) else [v])]
    extras = extras or {}
    meta = {"frames": {}, "roles": roles, "rotate": pack["rotate"], "web": "web",
            "tip": pack["tip"], "tipEnd": pack["tipEnd"],
            "shot": [n for n in pack.get("shot", []) if n in extras],
            "burst": [n for n in pack.get("burst", []) if n in extras]}
    for n in dict.fromkeys(names):
        if measured:
            box, (hx, hy), tx = measured[n]
            f = frames_src[n].convert("RGBA").crop(box)
        else:
            f, (hx, hy), tx = figure(frames_src[n])
        f.save(out / f"{n}.png")
        meta["frames"][n] = {"w": f.width, "h": f.height, "hx": hx, "hy": hy, "tx": tx}
    web = web_img.convert("RGBA").rotate(pack["webTurn"], expand=True)
    web.crop(web.getbbox()).save(out / "web.png")
    for n, im in list(tip_imgs.items()) + list(extras.items()):
        im.save(out / f"{n}.png")
    (out / "frames.json").write_text(json.dumps(meta))


def build_folder(pack, pictures, out):
    """A game's ripped frames: <...>/Spider-Man/NN [Skin]/<frame>.png, with the
    web art beside the skin folders."""
    roots = [p for p in pictures.rglob("Web.png") if pack["find"] in str(p)]
    if not roots:
        return None
    root = roots[0].parent
    tips = {n: Image.open(root / f"{n}.png") for n in ([pack["tip"]] if pack["tip"] else []) + pack["tipEnd"]}
    web = Image.open(root / f"{pack['web']}.png")
    # The projectile and its burst: optional, all or nothing.
    try:
        extras = {n: Image.open(root / f"{n}.png") for n in pack.get("shot", []) + pack.get("burst", [])}
    except FileNotFoundError as e:
        print(f"  no projectile art ({e.filename} missing): webs splat without shots")
        extras = {}
    names = [n for v in pack["roles"].values() for n in (v if isinstance(v, list) else [v])]
    skins = []
    measured = None
    for d in sorted(p for p in root.iterdir() if p.is_dir()):
        m = re.match(r"^(\d+) \[(.+)\]$", d.name)
        if not m or m.group(1) == "00":
            continue
        # "06 [Black - Black Suit]" -> "Black Suit"; "01 [Default]" -> "Default".
        name = m.group(2).split(" - ")[-1]
        try:
            frames = {n: Image.open(d / f"{n}.png") for v in pack["roles"].values()
                      for n in (v if isinstance(v, list) else [v])}
        except FileNotFoundError as e:
            print(f"  skipping skin {d.name}: {e.filename} missing")
            continue
        # The first real skin (Default) is measured; the others are the same
        # frames recoloured (a black or white suit has no red to find).
        if measured is None:
            measured = {n: measure(frames[n]) for n in names}
        sid = slug(name)
        write_skin(out / sid, pack, frames, web, tips, measured, extras)
        skins.append({"id": sid, "name": name})
    return skins


def build_sheet(pack, pictures, out):
    """One sprite sheet: rows cut at empty columns, frames named rowN_i."""
    found = sorted(pictures.rglob(f"*{pack['find']}"))
    if not found:
        return None
    sheet = Image.open(found[0])
    frames = {}
    for row, box in pack["rows"].items():
        for i, f in enumerate(cut_row(sheet, box, pack["background"])):
            frames[f"{row}_{i}"] = f
    write_skin(out / "default", pack, frames, frames[pack["web"]], {})
    return [{"id": "default", "name": "Default"}]


def main():
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--pictures", type=Path, default=Path.home() / "Pictures")
    ap.add_argument("--out", type=Path, default=data / "vesta/sprites")
    args = ap.parse_args()

    packs = json.loads((HERE / "packs.json").read_text())
    index = {"packs": []}
    for pid, pack in packs.items():
        build = build_folder if pack["kind"] == "folder" else build_sheet
        tmp = args.out / f".{pid}.new"
        shutil.rmtree(tmp, ignore_errors=True)
        skins = build(pack, args.pictures, tmp) if args.pictures.is_dir() else None
        if not skins:
            shutil.rmtree(tmp, ignore_errors=True)
            print(f"{pid}: no source found in {args.pictures} (looked for '{pack['find']}'), skipped")
            continue
        # Swapped in whole, so a running shell never reads a half-built pack.
        final = args.out / pid
        shutil.rmtree(final, ignore_errors=True)
        tmp.rename(final)
        index["packs"].append({"id": pid, "name": pack["name"], "skins": skins})
        print(f"{pid}: {len(skins)} skin(s): {', '.join(s['name'] for s in skins)}")
    if not index["packs"]:
        print("nothing built")
        return 1
    args.out.mkdir(parents=True, exist_ok=True)
    # Written whole then moved in, so the shell never reads half a file.
    tmp_index = args.out / ".index.json.new"
    tmp_index.write_text(json.dumps(index, indent=2) + "\n")
    os.replace(tmp_index, args.out / "index.json")
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
