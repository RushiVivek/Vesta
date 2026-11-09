import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// The phone's status bar: the time on the left, a camera dot in the middle,
// network and battery on the right. Just for looking at; it doesn't open.
Item {
    id: root

    height: 30

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm")
        color: "white"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        font.weight: Font.DemiBold
    }

    // The front camera.
    Rectangle {
        anchors.centerIn: parent
        width: 11
        height: 11
        radius: 6
        color: "#050507"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.network(Network.kind, Network.strength)
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 14
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Battery.present
            text: Icons.battery(Battery.percent, Battery.charging)
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 14
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Battery.present
            text: Battery.percent + "%"
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
    }
}
