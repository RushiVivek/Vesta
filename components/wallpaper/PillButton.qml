import QtQuick
import qs.core

// A rounded button in the picker's bars: an icon, a label, or both.
// `accent` fills it with the accent colour (the main action); `active`
// marks the chosen one of a group (a source tab, the open menu's button).
ModeFrame {
    id: root
    role: "control"
    filled: accent
    textColor: accent || active ? Theme.onAccent : Theme.text

    property string icon
    property string label
    property bool accent: false
    // `active` (the chosen one of a group) is ModeFrame's own.
    // The icon in the accent colour without filling the button (the heart).
    property bool iconLit: false
    signal clicked

    implicitHeight: 34
    implicitWidth: row.implicitWidth + (label !== "" ? 28 : 18)
    radius: Theme.corner(height / 2)
    color: accent || active ? Theme.accent : mouse.containsMouse ? Theme.surface : "transparent"
    opacity: enabled ? 1 : 0.35
    // Reachable with Tab where a view asks for it (the settings view).
    borderWidth: activeFocus ? 2 : 0
    borderColor: Theme.text

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            clicked();
        }
    }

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
            color: root.accent || root.active ? root.foreground : root.iconLit ? root.emphasis : root.foreground
            font.family: Theme.iconFont
            font.pixelSize: 17
        }

        Text {
            visible: root.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            font.weight: root.strong ? Font.ExtraBold : root.accent ? Font.DemiBold : Font.Medium
            font.capitalization: root.capitalization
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
