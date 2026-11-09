import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// Battery and time left, and the Power and Settings buttons when those
// components are installed.
Item {
    id: root

    readonly property bool hasSettings: Registry.components.indexOf("settings") !== -1
    readonly property bool hasPower: Registry.components.indexOf("power") !== -1

    implicitHeight: Battery.present || hasSettings || hasPower ? 22 : 0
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
            font.pixelSize: Theme.body(12)
        }
    }

    // Closes quick settings and opens the power screen.
    Text {
        visible: root.hasPower
        anchors.right: gearIcon.visible ? gearIcon.left : parent.right
        anchors.rightMargin: gearIcon.visible ? 14 : 0
        anchors.bottom: parent.bottom
        text: String.fromCodePoint(0xF0425)
        color: power.containsMouse ? Theme.accent : Theme.subtext
        font.family: Theme.iconFont
        font.pixelSize: 15

        MouseArea {
            id: power
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                QuickSettings.close();
                PowerPanel.open = true;
            }
        }
    }

    // Closes quick settings and opens Settings.
    Text {
        id: gearIcon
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
