pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "lib/units.js" as U

// The laptop battery, if there is one. Desktops report a "display device"
// too, so `present` is what tells the bar whether to show anything.
Singleton {
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property int percent: U.toPercent(device?.percentage)
    readonly property bool charging: device?.state === UPowerDeviceState.Charging
    // "3 h 10 m" until empty (or until full while charging); "" if unknown.
    readonly property string timeLeft: U.duration(charging ? device?.timeToFull : device?.timeToEmpty)
}
