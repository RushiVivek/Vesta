#!/usr/bin/env bash
# Installs the shell, or just the parts you pick.
#
#   ./install.sh                                  everything
#   ./install.sh --components bar                 only the bar
#   ./install.sh --modes spiderman,sekiro         pick modes (Normal is always included)
#   ./install.sh --dest DIR --no-deps             elsewhere, without touching packages
#   --force                                       install into a non-empty folder that
#                                                 isn't a previous install
#
# Then run it with:  qs -c vesta   (or qs -p DIR for a custom --dest)
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
dest="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/vesta"
deps=1
force=0
components=""
modes=""

# The list of what exists lives in one place, core/lib/registry.js.
names_of() {
    grep -E "^var $1 = " "$repo/core/lib/registry.js" | grep -oE '"[^"]+"' | tr -d '"' | tr '\n' ' '
}
all_components="$(names_of ALL_COMPONENTS)"
all_modes="$(names_of ALL_MODES)"

usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --components) components="$2"; shift 2 ;;
        --modes) modes="$2"; shift 2 ;;
        --dest) dest="$2"; shift 2 ;;
        --no-deps) deps=0; shift ;;
        --force) force=1; shift ;;
        -h|--help) usage ;;
        *) echo "unknown option: $1" >&2; usage 2 ;;
    esac
done

# Default: every component; every mode except the test-only "debug".
[[ -z "$components" ]] && components="$all_components"
if [[ -z "$modes" ]]; then
    for m in $all_modes; do
        if [[ "$m" != debug ]]; then modes+="$m "; fi
    done
fi
components="${components//,/ }"
# Normal is the fallback for everything other modes leave out.
modes="normal ${modes//,/ }"

# Keep the canonical order and drop repeats; refuse unknown names before
# anything is copied.
pick() { # wanted, all, kind
    local out="" name
    for name in $1; do
        if [[ " $2 " != *" $name "* ]]; then
            echo "unknown $3 '$name'. Valid: $2" >&2
            exit 2
        fi
    done
    for name in $2; do
        [[ " $1 " == *" $name "* ]] && out+="$name "
    done
    echo "$out"
}
components="$(pick "$components" "$all_components" component)"
modes="$(pick "$modes" "$all_modes" mode)"

if [[ "$(realpath -m "$dest")" == "$repo" ]]; then
    echo "--dest is the repo itself; pick another folder" >&2
    exit 2
fi

# Installing replaces folders named core, modes, ... in --dest. In a folder
# that isn't a previous install (say --dest ~ by mistake) those could be the
# user's own, so refuse unless told otherwise.
if [[ -d "$dest" && -n "$(ls -A "$dest")" && ! -f "$dest/installed.json" && $force -eq 0 ]]; then
    echo "$dest is not empty and isn't a previous install; use --force to install there anyway" >&2
    exit 2
fi

if [[ $deps -eq 1 ]]; then
    needed="quickshell"
    for c in $components; do
        [[ -f "$repo/components/$c/deps" ]] && needed+=" $(tr '\n' ' ' < "$repo/components/$c/deps")"
    done
    missing=""
    for pkg in $(echo "$needed" | tr ' ' '\n' | sort -u); do
        pacman -Q "$pkg" >/dev/null 2>&1 || missing+=" $pkg"
    done
    if [[ -n "$missing" ]]; then
        echo "installing:$missing"
        sudo pacman -S --needed $missing
    fi

    # AUR packages (components/<name>/aur: "<package> <command>" per line).
    # Skipped when the command is already there, from whatever package
    # (e.g. a locally built one), so nothing conflicts.
    helper=""
    for h in paru yay; do
        command -v "$h" >/dev/null && { helper=$h; break; }
    done
    for c in $components; do
        [[ -f "$repo/components/$c/aur" ]] || continue
        # The list is read on fd 3, so the helper keeps the terminal for its
        # prompts (PKGBUILD review, confirmation) instead of reading the list.
        while read -r pkg cmd <&3; do
            [[ -z "$pkg" ]] && continue
            command -v "$cmd" >/dev/null && continue
            if [[ -n "$helper" ]]; then
                echo "installing from the AUR: $pkg"
                "$helper" -S --needed "$pkg"
            else
                echo "$c needs $pkg from the AUR (no paru or yay found): install it yourself" >&2
            fi
        done 3< "$repo/components/$c/aur"
    done
fi

# Replace only what this script owns, so a reinstall also removes
# components you no longer picked.
mkdir -p "$dest"
rm -rf "$dest/core" "$dest/services" "$dest/palettes" "$dest/components" "$dest/modes" "$dest/extras" \
       "$dest/shell.qml" "$dest/installed.json"
cp -r "$repo/shell.qml" "$repo/core" "$repo/services" "$repo/palettes" "$repo/extras" "$dest/"
mkdir -p "$dest/components" "$dest/modes"
for c in $components; do cp -r "$repo/components/$c" "$dest/components/"; done
for m in $modes; do cp -r "$repo/modes/$m" "$dest/modes/"; done

# A mode's own cursor theme (modes/<m>/cursor/<theme>/, built and committed)
# goes where Hyprland and GTK look for themes. Each copy is marked with this
# install's folder, so only our own older copy is ever replaced, and it is
# removed again when its mode is no longer installed.
icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
mark=".vesta-install"
ours() { [[ -f "$1/$mark" && "$(cat "$1/$mark")" == "$dest" ]]; }
cursors=""
for m in $modes; do
    for theme in "$repo/modes/$m"/cursor/*/index.theme; do
        [[ -f "$theme" ]] || continue
        dir="$(dirname "$theme")"
        name="$(basename "$dir")"
        # Unmarked but the same index.theme: a copy from before the mark.
        if [[ -e "$icons/$name" ]] && ! ours "$icons/$name" && ! cmp -s "$theme" "$icons/$name/index.theme"; then
            echo "cursor theme $name: $icons/$name isn't Vesta's, left as it is (rename or remove it to get the mode's cursor)" >&2
            continue
        fi
        mkdir -p "$icons"
        rm -rf -- "${icons:?}/$name"
        cp -r "$dir" "$icons/$name"
        printf '%s\n' "$dest" > "$icons/$name/$mark"
        cursors+="$name "
    done
done
for old in "$icons"/*/; do
    old="${old%/}"
    if ours "$old" && [[ " $cursors" != *" $(basename "$old") "* ]]; then rm -rf -- "$old"; fi
done

to_json() { local out="" n; for n in $1; do out+="\"$n\","; done; echo "[${out%,}]"; }
printf '{\n    "components": %s,\n    "modes": %s\n}\n' "$(to_json "$components")" "$(to_json "$modes")" > "$dest/installed.json"

echo "installed to $dest"
echo "  components: ${components:-none}"
echo "  modes:      $modes"
if [[ -n "$cursors" ]]; then echo "  cursor theme: $cursors"; fi

# A mode's lock-screen extras outside Vesta (Spider-Man's Darwan sprites),
# run from the repo; they report and never fail the install.
for m in $modes; do
    hook="$repo/modes/$m/lock-sprites.sh"
    if [[ -x "$hook" ]]; then "$hook" || true; fi
done
