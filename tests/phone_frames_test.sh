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
    StatusBar:strip StatusBar:pill NavBar:strip NavButton:key
    TopButton:control
    PhoneBody:tag
    common/PillButton:control common/Tabs:control common/Chips:control
    common/Switch:track common/Switch:knob common/Field:control
    RingPopup:caption
    music/ControlButton:control music/Progress:track music/PlayerSwitch:control
    calculator/CalculatorApp:control
    kdeconnect/PhoneAction:control
)
fail=0
for pair in "${ROLES[@]}"; do
    file="${pair%%:*}.qml" role="${pair#*:}"
    grep -q "role: \"$role\"" "$file" || { echo "phone frames: $file has no ModeFrame with role \"$role\""; fail=1; }
done
# A control that's now a ModeFrame takes borderWidth / borderColor; the
# old `border.` group no longer exists there, and setting it stops the whole
# phone from loading.
for ctl in Field PillButton TopButton Switch PhoneAction ControlButton NavButton; do
    while IFS= read -r hit; do
        echo "phone frames: $hit sets border.* on a $ctl (use borderWidth / borderColor)"; fail=1
    done < <(grep -rn -A12 --include='*.qml' "^\s*$ctl {" . | grep -E "^\./[^:]+-[0-9]+-\s*border\." | sed 's/-\([0-9]*\)-.*/:\1/')
done
[[ $fail -eq 0 ]] && echo "phone frames: ok"
exit $fail
