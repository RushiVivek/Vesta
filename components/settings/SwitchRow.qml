import QtQuick
import qs.core

// A labelled on/off switch: click it, or Tab to it and press Space or
// Enter. The page writes the setting in onToggled.
Item {
    id: root

    property string label
    property bool checked: false
    signal toggled(bool on)

    width: parent?.width ?? 0
    implicitHeight: 40
    activeFocusOnTab: true

    Keys.onSpacePressed: toggled(!checked)
    Keys.onReturnPressed: toggled(!checked)
    Keys.onEnterPressed: toggled(!checked)

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    ModeFrame {
        role: "track"
        id: switchTrack
        active: root.checked
        borderWidth: 0
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 18
        radius: 9
        color: root.checked ? Theme.accent : Theme.overlay

        ModeFrame {
            role: "knob"
            id: knobDot
            borderWidth: 0
            x: root.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: root.checked ? Theme.onAccent : Theme.subtext
        }
        FocusRing {
            on: root.activeFocus
            radius: 12
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
