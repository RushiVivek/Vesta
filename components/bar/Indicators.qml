import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Network, Bluetooth, volume and battery at a glance. With quick settings
// installed, clicking any of them opens it.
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
                color: Bluetooth.connectedDevice !== null ? BarColors.emphasis : BarColors.foreground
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
                color: Audio.muted ? BarColors.muted : BarColors.foreground
            }
        }

        // Beside the row, not in it (see MediaChip.qml). Left click opens
        // quick settings (or mutes, without it), right click mutes, scroll
        // changes the volume.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton && root.canOpen)
                    QuickSettings.toggle();
                else
                    Audio.toggleMute();
            }
            onWheel: wheel => Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    // Desktops have no battery; showing "0%" there would be wrong.
    Item {
        visible: Battery.present
        implicitWidth: battery.implicitWidth
        implicitHeight: battery.implicitHeight

        Row {
            id: battery
            spacing: 4

            Glyph {
                text: Icons.battery(Battery.percent, Battery.charging)
                color: Battery.percent <= 15 && !Battery.charging ? BarColors.alert : BarColors.foreground
            }
            Label {
                text: Battery.percent + "%"
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.canOpen
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: QuickSettings.toggle()
        }
    }
}
