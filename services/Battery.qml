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
}
