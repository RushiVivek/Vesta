#!/usr/bin/env bash
# Every surface that appears (a ModeSurface) must be drawn by the mode
# (a ModeFrame or ModeTitle), or a mode can't restyle it and it keeps
# Normal's look. PENDING lists files not converted yet; listing one that's
# already converted fails too, so the list can't go stale.
set -uo pipefail
cd "$(dirname "$0")/.."
PENDING=(
    components/launcher/AppGrid.qml
    components/launcher/Spotlight.qml
    components/notifications/HistoryPanel.qml
    components/notifications/Popups.qml
    components/osd/Osd.qml
    components/overview/AltTab.qml
    components/overview/FocusView.qml
    components/overview/OverviewGrid.qml
    components/phone/PhoneCentre.qml
    components/power/PowerScreen.qml
    components/quicksettings/Panel.qml
    components/settings/SettingsWindow.qml
    components/specials/AppMenu.qml
    components/specials/LayoutPicker.qml
    components/sysmon/SysmonWindow.qml
    components/wallpaper/PickerWindow.qml
)
fail=0
pending() { local f; for f in "${PENDING[@]}"; do [[ "$f" == "$1" ]] && return 0; done; return 1; }
while IFS= read -r file; do
    if grep -qE "ModeFrame|ModeTitle" "$file"; then
        pending "$file" && { echo "frames: $file is converted; take it off PENDING"; fail=1; }
    else
        pending "$file" || { echo "frames: $file has a ModeSurface but no ModeFrame"; fail=1; }
    fi
done < <(grep -rl "ModeSurface {" components --include='*.qml' | sort)
[[ $fail -eq 0 ]] && echo "frames: ok"
exit $fail
