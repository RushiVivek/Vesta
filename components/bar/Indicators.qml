import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Network, Bluetooth, volume and battery at a glance. With quick settings
// installed, the network and Bluetooth icons open it.
Row {
    id: root

    spacing: Theme.spacing * 1.5
    readonly property bool canOpen: Registry.components.indexOf("quicksettings") !== -1

    Item {
        implicitWidth: connection.implicitWidth
        implicitHeight: connection.implicitHeight

        Row {
            id: connection
            spacing: Theme.spacing

            Glyph {
                text: Icons.network(Network.kind, Network.strength)
            }
            // Only while Bluetooth is on; accent when a device is connected.
            Glyph {
                visible: Bluetooth.available && Bluetooth.on
                text: Icons.bluetooth(Bluetooth.on, Bluetooth.connectedDevice !== null)
                color: Bluetooth.connectedDevice !== null ? Theme.accent : Theme.text
            }
        }

        // Beside the row, not in it (see MediaChip.qml).
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            enabled: root.canOpen
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: QuickSettings.toggle()
        }
    }

    // Scroll to change volume, click to mute.
    Item {
        implicitWidth: volume.implicitWidth
        implicitHeight: volume.implicitHeight

        Row {
            id: volume
            spacing: 4

            Glyph {
                text: Icons.volume(Audio.volume, Audio.muted)
            }
            Label {
                text: Math.round(Audio.volume * 100) + "%"
                color: Audio.muted ? Theme.subtext : Theme.text
            }
        }

        // Beside the row, not in it (see MediaChip.qml).
        MouseArea {
            anchors.fill: parent
            onClicked: Audio.toggleMute()
            onWheel: wheel => Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    // Desktops have no battery; showing "0%" there would be wrong.
    Row {
        visible: Battery.present
        spacing: 4

        Glyph {
            text: Icons.battery(Battery.percent, Battery.charging)
            color: Battery.percent <= 15 && !Battery.charging ? Theme.urgent : Theme.text
        }
        Label {
            text: Battery.percent + "%"
        }
    }
}
