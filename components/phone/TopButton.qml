import QtQuick
import qs.core

// A small round icon button on the phone's top row.
Rectangle {
    id: root

    property int glyph
    property string tip
    Accessible.name: tip
    signal clicked

    width: 32
    height: 32
    radius: 16
    color: mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.25)

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: "white"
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
