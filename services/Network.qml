pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import "lib/units.js" as U
import "lib/devices.js" as D

// How this machine is online right now, and the Wi-Fi controls quick
// settings uses. Wired wins over wifi when both are up, since that's the
// connection traffic actually uses.
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null

    readonly property string kind: wired ? "wired" : wifiNetwork ? "wifi" : "none"
    readonly property string name: kind === "wifi" ? (wifiNetwork.name ?? "") : ""
    readonly property int strength: kind === "wifi" ? U.toPercent(wifiNetwork.signalStrength) : 0

    // ── Wi-Fi controls ──
    readonly property bool wifiOn: Networking.wifiEnabled

    function setWifiOn(on: bool) {
        Networking.wifiEnabled = on;
    }

    // Scan only while someone is looking at the list: scanning costs battery.
    property bool scanning: false
    Binding {
        target: root.wifi
        property: "scannerEnabled"
        value: root.scanning
        when: root.wifi !== null
    }

    // Plain objects for the list (see lib/devices.js); `ref` is the network.
    readonly property var networks: root.wifi ? D.sortNetworks(root.wifi.networks.values.map(n => ({
            name: n.name,
            connected: n.connected,
            known: n.known,
            strength: U.toPercent(n.signalStrength),
            secure: n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe,
            ref: n
        }))) : []

    // Saved and open networks connect as they are; a new secured one needs
    // its password.
    function join(net, password: string) {
        if (net.known || !net.secure)
            net.ref.connect();
        else
            net.ref.connectWithPsk(password);
    }

    function forget(net) {
        net.ref.forget();
    }

    // A connection attempt that failed (wrong password, out of range...).
    signal failed(string name)

    Instantiator {
        model: root.wifi ? root.wifi.networks : null
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason) {
                root.failed(modelData.name);
            }
        }
    }
}
