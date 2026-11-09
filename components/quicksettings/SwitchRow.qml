import QtQuick
import qs.core

// A setting with an on/off switch: a title, an optional line explaining it.
ModeFrame {
    id: root
    role: "control"
    borderWidth: 0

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
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.Normal
            wrapMode: Text.Wrap
        }
        Text {
            visible: root.detail !== ""
            width: parent.width
            text: root.detail
            color: root.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            wrapMode: Text.Wrap
        }
    }

    // The switch: a track with a dot that sits right when on.
    ModeFrame {
        id: knob
        role: "track"
        active: root.on
        borderWidth: 0
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 18
        radius: 9
        color: root.on ? Theme.accent : Theme.overlay

        ModeFrame {
            role: "knob"
            borderWidth: 0
            x: root.on ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: root.on ? Theme.onAccent : Theme.subtext
        }
    }
}
