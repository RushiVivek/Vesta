import QtQuick
import qs.core

// A wide button in the Phone app: an icon and a label.
Rectangle {
    id: root

    property int glyph
    property string label
    signal clicked

    width: parent?.width ?? 0
    height: 48
    radius: 14
    opacity: enabled ? 1 : 0.4
    color: mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.12)

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: String.fromCodePoint(root.glyph)
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 20
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
