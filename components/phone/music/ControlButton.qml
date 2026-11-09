import QtQuick
import qs.core

// A player control: an icon, round and white-filled for play/pause
// (`filled`, the frame's), dimmed when its mode is off (`dim`, shuffle and
// repeat). The mode draws it as one of its controls.
ModeFrame {
    id: root

    property int glyph
    property int size: 22
    property bool dim: false
    signal clicked

    width: filled ? size + 24 : size + 8
    height: width
    radius: width / 2
    role: "control"
    borderWidth: 0
    color: filled ? "white" : "transparent"
    textColor: filled ? "#202020" : Qt.rgba(1, 1, 1, dim ? 0.45 : 1)
    scale: mouse.pressed ? 0.9 : 1

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: root.foreground
        font.family: Theme.iconFont
        font.pixelSize: root.size
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
