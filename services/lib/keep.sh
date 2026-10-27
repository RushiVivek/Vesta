# Copies a wallpaper into a folder, never over another file.
# sh keep.sh <dir> <name> <src> <file|url> [known]
# `known` is where this wallpaper was put before; when it is still there, in
# <dir>, nothing is copied. Otherwise the copy (cp, or a download) goes to a
# hidden temp file in <dir> first. A free name is then taken with mv -n (so a
# file made meanwhile is never overwritten); a taken name with the same
# contents means it's already there; one with different contents goes to the
# next free "name (2).ext". The final path is printed. Exit 0 for a new copy,
# 3 when it was already there, 1 when it failed. <dir> is made if missing.
dir=$1; name=$2; src=$3; mode=$4; known=${5-}
case $known in
    "$dir"/*) if [ -e "$known" ]; then printf %s "$known"; exit 3; fi ;;
esac
mkdir -p -- "$dir" && tmp=$(mktemp "$dir/.keep.XXXXXX") || exit 1
trap 'rm -f "$tmp"' EXIT
# A url comes from a remote reply: https only, redirects included, so it
# can't read a local file:// or reach another protocol.
if [ "$mode" = url ]; then curl -fL --proto =https --proto-redir =https --max-time 120 -o "$tmp" --url "$src"; else cp -- "$src" "$tmp"; fi || exit 1
chmod 644 "$tmp"
stem=${name%.*}; ext=""; case $name in *.*) ext=.${name##*.};; esac
cand=$name; n=1
while [ $n -lt 500 ]; do
    if [ ! -e "$dir/$cand" ]; then
        mv -n -- "$tmp" "$dir/$cand"
        if [ ! -e "$tmp" ]; then printf %s "$dir/$cand"; exit 0; fi
    fi
    if [ -e "$dir/$cand" ] && cmp -s -- "$tmp" "$dir/$cand"; then printf %s "$dir/$cand"; exit 3; fi
    n=$((n + 1)); cand="$stem ($n)$ext"
done
exit 1
