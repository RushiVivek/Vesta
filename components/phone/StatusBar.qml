import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons
import "../../services/lib/phone.js" as P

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

    // A block behind the time, if the mode draws one (Normal: none); the
    // time stays where it is.
    ModeFrame {
        id: timeBlock
        role: "pill"
        active: true
        textColor: strip.foreground
        x: statusTime.x - 10
        width: statusTime.width + 20
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 4
        color: "transparent"
        borderWidth: 0
    }

    Text {
        id: statusTime
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        // As the bar shows it: 12-hour with AM / PM.
        readonly property var face: P.clockFace(clock.hours, clock.minutes, Settings.clock24h)
        text: face.ap === "" ? face.time : face.time + " " + face.ap
        color: timeBlock.foreground
        // The mode's lettering, like the bar's clock.
        font.family: Theme.titleFont
        font.pixelSize: Theme.title(13)
        font.weight: Theme.titleWeight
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
