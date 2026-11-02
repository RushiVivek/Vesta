import QtQuick
import qs.core

// An on/off switch on the phone.
Rectangle {
    id: root

    property bool checked: false
    signal toggled(bool on)

    width: 44
    height: 26
    radius: 13
    color: checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.2)

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        width: 20
        height: 20
        radius: 10
        y: 3
        x: root.checked ? root.width - width - 3 : 3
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
