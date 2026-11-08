#!/usr/bin/env bash
# Builds the vesta-spider cursor theme from src/*.svg into vesta-spider/:
# XCursor files (GTK, X apps) and hyprcursor ones (Hyprland). The result is
# committed, so installing needs none of these tools: rsvg-convert,
# uv (runs xcursor.py with Pillow; xcursorgen isn't needed) and
# hyprcursor-util.
set -euo pipefail
cd "$(dirname "$0")"
name=vesta-spider
board=32
# 40 too: a common XCURSOR_SIZE, and XCursor apps pick the nearest size.
sizes=(24 32 40 48 64)
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

out="$work/$name"
mkdir -p "$out/cursors" "$work/hc/hyprcursors"

while read -r shape hx hy; do
    [[ -z "$shape" || "$shape" == \#* ]] && continue
    svg="src/$shape.svg"
    args=()
    for s in "${sizes[@]}"; do
        rsvg-convert -w "$s" -h "$s" "$svg" -o "$work/$shape-$s.png"
        args+=("$s:$work/$shape-$s.png")
    done
    uv run -q --with pillow python -I xcursor.py "$out/cursors/$shape" "$hx" "$hy" "$board" "${args[@]}"

    # hyprcursor takes the SVG itself and the hotspot as a fraction.
    dir="$work/hc/hyprcursors/$shape"
    mkdir -p "$dir"
    cp "$svg" "$dir/$shape.svg"
    {
        echo "resize_algorithm = bilinear"
        echo "hotspot_x = $(awk -v v="$hx" -v b="$board" 'BEGIN { printf "%.4f", v / b }')"
        echo "hotspot_y = $(awk -v v="$hy" -v b="$board" 'BEGIN { printf "%.4f", v / b }')"
        echo "define_size = 0, $shape.svg"
        for alias in $(awk -v s="$shape" '$1 == s { for (i = 2; i <= NF; i++) print $i }' aliases); do
            echo "define_override = $alias"
        done
    } > "$dir/meta.hl"
done < src/hotspots

# The X11 names apps still ask for, as links to the shapes.
while read -r shape rest; do
    [[ -z "$shape" || "$shape" == \#* ]] && continue
    for alias in $rest; do
        ln -sfn "$shape" "$out/cursors/$alias"
    done
done < aliases

cat > "$work/hc/manifest.hl" <<MANIFEST
name = $name
description = Vesta's Spider-Man mode cursor: red, inked, original art
version = 1
cursors_directory = hyprcursors
MANIFEST
hyprcursor-util --create "$work/hc" -o "$work" >/dev/null
cp -r "$work/theme_$name/manifest.hl" "$work/theme_$name/hyprcursors" "$out/"

cat > "$out/index.theme" <<THEME
[Icon Theme]
Name=$name
Comment=Vesta's Spider-Man mode cursor
# Shapes not drawn here come from Adwaita.
Inherits=Adwaita
THEME

rm -rf -- "$name"
mv "$out" "$name"
echo "built $name"
