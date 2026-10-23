pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import "lib/units.js" as U

// How this machine is online right now. Wired wins over wifi when both are
// up, since that's the connection traffic actually uses.
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null

    readonly property string kind: wired ? "wired" : wifiNetwork ? "wifi" : "none"
    readonly property string name: kind === "wifi" ? (wifiNetwork.name ?? "") : ""
    readonly property int strength: kind === "wifi" ? U.toPercent(wifiNetwork.signalStrength) : 0
}
