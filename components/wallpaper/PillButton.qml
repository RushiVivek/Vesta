import QtQuick
import qs.core

// A rounded button in the picker's bars: an icon, a label, or both.
// `accent` fills it with the accent colour (the main action); `active`
// marks the chosen one of a group (a source tab, the open menu's button).
Rectangle {
    id: root

    property string icon
    property string label
    property bool accent: false
    property bool active: false
    // The icon in the accent colour without filling the button (the heart).
    property bool iconLit: false
    signal clicked

    implicitHeight: 34
    implicitWidth: row.implicitWidth + (label !== "" ? 28 : 18)
    radius: height / 2
    color: accent || active ? Theme.accent : mouse.containsMouse ? Theme.surface : "transparent"
    opacity: enabled ? 1 : 0.35

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.accent || root.active ? Theme.onAccent : root.iconLit ? Theme.accent : Theme.text
            font.family: Theme.iconFont
            font.pixelSize: 17
        }

        Text {
            visible: root.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.accent || root.active ? Theme.onAccent : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: root.accent ? Font.DemiBold : Font.Medium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
