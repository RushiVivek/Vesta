import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Battery and time left. The Settings and Power buttons join this row when
// those screens exist.
Item {
    implicitHeight: Battery.present ? 22 : 0
    visible: Battery.present

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.surface
    }

    Row {
        anchors.bottom: parent.bottom
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.battery(Battery.percent, Battery.charging)
            color: Battery.percent <= 15 && !Battery.charging ? Theme.urgent : Theme.text
            font.family: Theme.iconFont
            font.pixelSize: 15
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.percent + " %" + (Battery.timeLeft !== "" ? "  ·  " + Battery.timeLeft + (Battery.charging ? " to full" : " left") : "")
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }
}
