#!/usr/bin/env bash
# Component and mode folders are loaded by path, so their files can only see
# each other as types through a qmldir. This checks no file was left out.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
# Subfolders too: a component may keep each part (an app) in its own folder.
for dir in components/*/ components/*/*/ modes/*/; do
    for file in "$dir"*.qml; do
        [[ -e "$file" ]] || continue
        name="$(basename "$file" .qml)"
        # Entry points are loaded by path and never referenced as types.
        [[ "$name" == Main || "$name" == ModePack ]] && continue
        if ! grep -qE "^(singleton )?$name [0-9.]+ $name\.qml$" "${dir}qmldir" 2>/dev/null; then
            echo "qmldir: ${dir}qmldir is missing '$name 1.0 $name.qml'"
            fail=1
        fi
    done
done
[[ $fail -eq 0 ]] && echo "qmldir: ok"
exit $fail
