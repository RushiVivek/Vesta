import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Network, volume and battery at a glance.
Row {
    spacing: Theme.spacing * 1.5

    Glyph {
        text: Icons.network(Network.kind, Network.strength)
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
