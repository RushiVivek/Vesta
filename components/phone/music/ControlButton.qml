import QtQuick
import qs.core

// A player control: an icon, round and white-filled for play/pause
// (`filled`), dimmed when its mode is off (`dim`, shuffle and repeat).
Rectangle {
    id: root

    property int glyph
    property int size: 22
    property bool filled: false
    property bool dim: false
    signal clicked

    width: filled ? size + 24 : size + 8
    height: width
    radius: width / 2
    color: filled ? "white" : "transparent"
    scale: mouse.pressed ? 0.9 : 1

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: root.filled ? "#202020" : Qt.rgba(1, 1, 1, root.dim ? 0.45 : 1)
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
