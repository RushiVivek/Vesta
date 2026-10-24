import QtQuick
import qs.core

// A setting with an on/off switch: a title, an optional line explaining it.
Rectangle {
    id: root

    property string title
    property string detail
    property bool on: false
    signal toggled

    implicitHeight: text.implicitHeight + 16
    radius: Theme.radius - 3
    color: mouse.containsMouse ? Theme.surface : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    Column {
        id: text
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: knob.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            wrapMode: Text.Wrap
        }
        Text {
            visible: root.detail !== ""
            width: parent.width
            text: root.detail
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }
    }

    // The switch: a track with a dot that sits right when on.
    Rectangle {
        id: knob
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 18
        radius: 9
        color: root.on ? Theme.accent : Theme.overlay

        Rectangle {
            x: root.on ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: root.on ? Theme.onAccent : Theme.subtext
        }
    }
}
