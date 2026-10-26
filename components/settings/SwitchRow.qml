import QtQuick
import qs.core

// A labelled on/off switch. The page writes the setting in onToggled.
Item {
    id: root

    property string label
    property bool checked: false
    signal toggled(bool on)

    width: parent?.width ?? 0
    implicitHeight: 40

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 18
        radius: 9
        color: root.checked ? Theme.accent : Theme.overlay

        Rectangle {
            x: root.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: root.checked ? Theme.onAccent : Theme.subtext
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
