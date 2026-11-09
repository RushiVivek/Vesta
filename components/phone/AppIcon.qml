import QtQuick
import qs.core

// An app on the home screen: a rounded tile with its icon, and its name.
Item {
    id: root

    property string name
    property int glyph
    property color tint
    // Its number key on the home screen ("" = none shown).
    property string badge
    signal clicked

    width: 64
    height: 64 + 22

    Rectangle {
        id: tile
        width: 64
        height: 64
        radius: 18
        color: root.tint
        scale: mouse.pressed ? 0.92 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 90
            }
        }

        Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(root.glyph)
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 30
        }

        Rectangle {
            visible: root.badge !== ""
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: -4
            width: 20
            height: 20
            radius: 10
            color: Qt.rgba(0, 0, 0, 0.7)

            Text {
                anchors.centerIn: parent
                text: root.badge
                color: "white"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
                font.weight: Font.DemiBold
            }
        }
    }

    Text {
        anchors.top: tile.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: tile.horizontalCenter
        text: root.name
        color: "white"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
