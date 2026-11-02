import QtQuick
import qs.core

// A button on the phone's navigation bar: a white icon, with a soft round
// highlight under the pointer.
Item {
    id: root

    property int glyph
    property string tip
    signal clicked

    Accessible.name: tip
    width: 40
    height: 40

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.rgba(1, 1, 1, mouse.pressed ? 0.25 : mouse.containsMouse ? 0.14 : 0)
    }

    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.glyph)
        color: "white"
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
