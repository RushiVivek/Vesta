import QtQuick
import qs.core
import qs.services

// Paired and nearby Bluetooth devices. Discovery runs only while this page
// exists.
ListPage {
    id: root

    title: "Bluetooth"

    // The device whose last pairing failed (most likely it wanted a code).
    property string failedAddress: ""

    Component.onCompleted: Bluetooth.discovering = true
    Component.onDestruction: Bluetooth.discovering = false

    Connections {
        target: Bluetooth
        function onPairFailed(dev) {
            root.failedAddress = dev.address;
        }
    }

    Column {
        width: parent.width
        spacing: 2

        Text {
            visible: !Bluetooth.on || Bluetooth.devices.length === 0
            text: Bluetooth.on ? "Looking for devices…" : "Bluetooth is off"
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            topPadding: 6
            bottomPadding: 6
        }

        Repeater {
            model: Bluetooth.on ? Bluetooth.devices : []

            BluetoothRow {
                required property var modelData
                width: parent.width
                dev: modelData
                needsCode: root.failedAddress === modelData.address
                onActivated: {
                    root.failedAddress = "";
                    Bluetooth.activate(modelData);
                }
                onForgotten: Bluetooth.forget(modelData)
                onPairElsewhere: {
                    QuickSettings.close();
                    Bluetooth.pairInTerminal();
                }
            }
        }
    }
}
