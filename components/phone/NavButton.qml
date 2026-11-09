import QtQuick
import qs.core

// A key on the phone's navigation bar, drawn by the mode (Normal: a white
// icon with a soft round highlight under the pointer).
ModeFrame {
    id: root

    property int glyph
    property string tip
    signal clicked

    Accessible.name: tip
    role: "key"
    active: mouse.pressed
    width: 40
    height: 40
    radius: 20
    borderWidth: 0
    textColor: "white"
    color: Qt.rgba(1, 1, 1, mouse.pressed ? 0.25 : mouse.containsMouse ? 0.14 : 0)

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: root.foreground
        font.family: Theme.iconFont
        font.pixelSize: 20
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
