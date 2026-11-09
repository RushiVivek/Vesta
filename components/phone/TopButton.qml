import QtQuick
import qs.core

// A small round icon button on the phone's top row, drawn as the mode's
// control (Normal: a dim round button).
ModeFrame {
    id: root

    property int glyph
    property string tip
    Accessible.name: tip
    signal clicked

    role: "control"
    width: 32
    height: 32
    radius: 16
    borderWidth: 0
    textColor: "white"
    color: mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.25)

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: root.foreground
        font.family: Theme.iconFont
        font.pixelSize: 18
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
