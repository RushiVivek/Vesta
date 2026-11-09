#!/usr/bin/env bash
# The phone's parts are drawn by the mode: each file below must hand its
# box to a ModeFrame of the given role, or a mode can't dress it and it
# keeps Normal's look on every mode.
set -uo pipefail
cd "$(dirname "$0")/../components/phone"
ROLES=(
    HomeScreen:caption HomeScreen:tag
    AppIcon:tile AppIcon:badge AppIcon:tag
    NowPlayingStrip:bubble
    StatusBar:strip NavBar:strip NavButton:key
    TopButton:control
    PhoneBody:tag
)
fail=0
for pair in "${ROLES[@]}"; do
    file="${pair%%:*}.qml" role="${pair#*:}"
    grep -q "role: \"$role\"" "$file" || { echo "phone frames: $file has no ModeFrame with role \"$role\""; fail=1; }
done
[[ $fail -eq 0 ]] && echo "phone frames: ok"
exit $fail
