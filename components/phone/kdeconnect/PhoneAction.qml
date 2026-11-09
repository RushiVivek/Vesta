import QtQuick
import qs.core

// A wide button in the Phone app: an icon and a label.
ModeFrame {
    id: root

    property int glyph
    property string label
    signal clicked

    width: parent?.width ?? 0
    height: 48
    radius: 14
    opacity: enabled ? 1 : 0.4
    role: "control"
    borderWidth: 0
    textColor: "white"
    color: mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.12)

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: String.fromCodePoint(root.glyph)
            color: root.foreground
            font.family: Theme.iconFont
            font.pixelSize: 20
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.Normal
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
