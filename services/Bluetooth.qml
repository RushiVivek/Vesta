pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as BT
import "lib/devices.js" as D

// Bluetooth for quick settings and the bar: power, the device list, and
// connecting / pairing.
Singleton {
    id: root

    readonly property var adapter: BT.Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool on: adapter?.enabled ?? false

    function setOn(on: bool) {
        if (adapter)
            adapter.enabled = on;
    }

    // Discover nearby devices only while the list is open: it costs battery.
    property bool discovering: false
    Binding {
        target: root.adapter
        property: "discovering"
        value: root.discovering && root.on
        when: root.adapter !== null
    }

    readonly property var devices: root.adapter ? D.sortDevices(root.adapter.devices.values.map(d => ({
            name: d.name,
            address: d.address,
            connected: d.connected,
            paired: d.paired,
            ref: d
        }))) : []
    readonly property var connectedDevice: devices.find(d => d.connected)?.ref ?? null

    // Connected: disconnect. Paired: connect. New: pair, then connect once
    // pairing has gone through.
    function activate(dev) {
        const d = dev.ref;
        if (d.connected)
            d.disconnect();
        else if (d.paired)
            d.connect();
        else
            d.pair();
    }

    function forget(dev) {
        dev.ref.forget();
    }

    // Quickshell can't answer a PIN / "confirm this code" prompt and no
    // pairing agent runs here, so such devices are paired in bluetuith,
    // which brings its own agent.
    readonly property var terminalCommand: ["kitty", "-e", "bluetuith"]

    function pairInTerminal() {
        Quickshell.execDetached(terminalCommand);
    }

    // A pairing that ended without the device being paired: most often one
    // that needed a code.
    signal pairFailed(var dev)

    Instantiator {
        model: root.adapter ? root.adapter.devices : null
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPairingChanged() {
                if (modelData.pairing)
                    return;
                if (modelData.paired)
                    modelData.connect();
                else
                    root.pairFailed(modelData);
            }
        }
    }
}
