#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["win2xcur"]
# ///
"""Turns a Windows cursor pack (.ani/.cur files with an install.inf or a
.crs scheme) into a cursor theme Vesta can pick (Settings -> Look -> Cursor).

    scripts/import-cursors.py PACK.zip [--name NAME]
    scripts/import-cursors.py FOLDER   [--name NAME]

The theme goes to ${XDG_DATA_HOME:-~/.local/share}/icons/NAME/. Shapes the
pack doesn't draw come from Adwaita.
"""
import argparse
import os
import re
import shutil
import sys
import tempfile
import zipfile
from pathlib import Path

from win2xcur.parser import open_blob
from win2xcur.writer import to_x11

MARK = "# Imported by Vesta (scripts/import-cursors.py)"

# Windows' name for a cursor -> the XCursor names that show it (the first
# is the file, the rest link to it).
SHAPES = {
    "Arrow": "default left_ptr arrow top_left_arrow",
    "Help": "help question_arrow whats_this left_ptr_help",
    "AppStarting": "progress left_ptr_watch half-busy",
    "Wait": "wait watch",
    "Crosshair": "crosshair cross tcross",
    "IBeam": "text xterm ibeam",
    "NWPen": "pencil draft",
    "No": "not-allowed crossed_circle forbidden no-drop",
    "SizeNS": "ns-resize sb_v_double_arrow v_double_arrow size_ver n-resize s-resize top_side bottom_side row-resize split_v",
    "SizeWE": "ew-resize sb_h_double_arrow h_double_arrow size_hor e-resize w-resize left_side right_side col-resize split_h",
    "SizeNWSE": "nwse-resize size_fdiag bd_double_arrow nw-resize se-resize top_left_corner bottom_right_corner",
    "SizeNESW": "nesw-resize size_bdiag fd_double_arrow ne-resize sw-resize top_right_corner bottom_left_corner",
    "SizeAll": "move fleur all-scroll size_all grab openhand grabbing closedhand dnd-move",
    "Hand": "pointer hand2 hand1 pointing_hand hand",
    "UpArrow": "up-arrow sb_up_arrow",
}


def text_of(path: Path) -> str:
    raw = path.read_bytes()
    if raw[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return raw.decode("utf-16", "replace")
    return raw.decode("utf-8-sig", "replace")


def roles(folder: Path) -> dict[str, str]:
    """Which file draws which Windows cursor: { role: file name }."""
    out: dict[str, str] = {}
    for inf in sorted(folder.glob("*.inf")):
        for m in re.finditer(r'"Control Panel\\Cursors"\s*,\s*"(\w+)"\s*,\s*,\s*"([^"]+)"', text_of(inf)):
            out.setdefault(m.group(1), m.group(2).replace("\\", "/").rsplit("/", 1)[-1])
    for crs in sorted(folder.glob("*.crs")):
        role = None
        for line in text_of(crs).splitlines():
            line = line.strip()
            if line.startswith("[") and line.endswith("]"):
                role = line[1:-1]
            elif role and line.lower().startswith("path="):
                out.setdefault(role, line[5:].replace("\\", "/").rsplit("/", 1)[-1])
    return out


def find(folder: Path, name: str) -> Path | None:
    want = name.strip().lower()
    for f in folder.iterdir():
        if f.name.strip().lower() == want:
            return f
    return None


def unpack(pack: Path, to: Path) -> None:
    """Every file flat into `to`: a name in the zip never picks the folder."""
    with zipfile.ZipFile(pack) as z:
        for info in z.infolist():
            base = info.filename.replace("\\", "/").rsplit("/", 1)[-1]
            if info.is_dir() or base in ("", ".", ".."):
                continue
            (to / base).write_bytes(z.read(info))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pack", type=Path, help="a .zip or a folder of .ani/.cur files")
    ap.add_argument("--name", help="the theme's name (default: from the pack's name)")
    args = ap.parse_args()

    # "Hatsune-Miku-Set-29d741a9" -> "Hatsune-Miku-Set"
    name = args.name or re.sub(r"-[0-9a-f]{8}$", "", args.pack.stem if args.pack.is_file() else args.pack.name)
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 ._-]*", name):
        print(f"import-cursors: '{name}' can't be a theme name; pass --name", file=sys.stderr)
        return 2

    icons = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "icons"
    dest = icons / name
    index = dest / "index.theme"
    if dest.exists() and not (index.is_file() and MARK in index.read_text(errors="replace")):
        print(f"import-cursors: {dest} exists and wasn't imported by this script; pass another --name", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory() as tmp:
        src = args.pack
        if src.is_file():
            src = Path(tmp) / "pack"
            src.mkdir()
            unpack(args.pack, src)
        found = roles(src)
        if not found:
            print("import-cursors: no install.inf or .crs scheme in the pack, so nothing says which file is which cursor", file=sys.stderr)
            return 1

        built = Path(tmp) / "cursors"
        built.mkdir()
        done = []
        for role, names in SHAPES.items():
            file = find(src, found[role]) if role in found else None
            if file is None:
                continue
            first, *rest = names.split()
            try:
                (built / first).write_bytes(to_x11(open_blob(file.read_bytes()).frames))
            except Exception as e:  # one bad file doesn't lose the rest
                print(f"import-cursors: skipped {file.name}: {e}", file=sys.stderr)
                continue
            for alias in rest:
                (built / alias).symlink_to(first)
            done.append(first)
        if "default" not in done:
            print("import-cursors: the pack's normal pointer couldn't be converted", file=sys.stderr)
            return 1

        if dest.exists():
            shutil.rmtree(dest)
        dest.mkdir(parents=True)
        shutil.copytree(built, dest / "cursors", symlinks=True)
        index.write_text(f"[Icon Theme]\nName={name}\nComment=Converted from a Windows cursor pack\n{MARK}\n# Shapes the pack doesn't draw come from Adwaita.\nInherits=Adwaita\n")

    print(f"{name}: {len(done)} cursors in {dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
