import QtQuick
import qs.core

// An on/off switch on the phone: the mode's track and knob (Normal: an
// accent pill when on, a white dot).
ModeFrame {
    id: root

    property bool checked: false
    signal toggled(bool on)

    role: "track"
    active: checked
    width: 44
    height: 26
    radius: 13
    borderWidth: 0
    color: checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.2)

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    ModeFrame {
        role: "knob"
        width: 20
        height: 20
        radius: 10
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        borderWidth: 0
        color: "white"

        Behavior on x {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
