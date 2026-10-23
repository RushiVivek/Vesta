pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "lib/devices.js" as D

// The power profile (power-profiles-daemon): read it, or step to the next.
Singleton {
    id: root

    readonly property string profile: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver"
        : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    readonly property string label: profile === "power-saver" ? "Power saver" : profile === "performance" ? "Performance" : "Balanced"

    function cycle() {
        const next = D.nextProfile(profile, hasPerformance);
        PowerProfiles.profile = next === "power-saver" ? PowerProfile.PowerSaver
            : next === "performance" ? PowerProfile.Performance : PowerProfile.Balanced;
    }
}
