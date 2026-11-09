import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// The phone's status bar: the time on the left, a camera dot in the middle,
// network and battery on the right. Just for looking at; it doesn't open.
// The mode may draw a strip behind it (Normal: none, the wallpaper shows).
Item {
    id: root

    height: 30

    ModeFrame {
        id: strip
        role: "strip"
        anchors.fill: parent
        color: "transparent"
        borderWidth: 0
        textColor: "white"
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm")
        color: strip.foreground
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        font.weight: strip.strong ? Font.ExtraBold : Font.DemiBold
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
            color: strip.foreground
            font.family: Theme.iconFont
            font.pixelSize: 14
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Battery.present
            text: Icons.battery(Battery.percent, Battery.charging)
            color: strip.foreground
            font.family: Theme.iconFont
            font.pixelSize: 14
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Battery.present
            text: Battery.percent + "%"
            color: strip.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.weight: strip.strong ? Font.Bold : Font.Normal
        }
    }
}
