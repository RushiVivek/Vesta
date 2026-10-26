import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Battery and time left, and the Settings button when that component is
// installed. The Power button joins this row when that screen exists.
Item {
    id: root

    readonly property bool hasSettings: Registry.components.indexOf("settings") !== -1

    implicitHeight: Battery.present || hasSettings ? 22 : 0
    visible: implicitHeight > 0

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.surface
    }

    Row {
        visible: Battery.present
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

    // Closes quick settings and opens Settings.
    Text {
        visible: root.hasSettings
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        text: String.fromCodePoint(0xF0493)
        color: gear.containsMouse ? Theme.accent : Theme.subtext
        font.family: Theme.iconFont
        font.pixelSize: 15

        MouseArea {
            id: gear
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                QuickSettings.close();
                SettingsPanel.show("look");
            }
        }
    }
}
