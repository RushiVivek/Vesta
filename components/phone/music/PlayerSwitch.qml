import QtQuick
import qs.core
import qs.services

// Which player Music shows, when more than one is open: a chip with its
// name; a click lists the others. The pick is shared with the bar and the
// media keys (Media.picked).
Item {
    id: root

    property bool listOpen: false

    visible: Media.players.length > 1
    width: chip.width
    height: chip.height

    Rectangle {
        id: chip
        width: name.implicitWidth + 24
        height: 26
        radius: 13
        color: Qt.rgba(0, 0, 0, 0.35)

        Text {
            id: name
            anchors.centerIn: parent
            text: (Media.player?.identity ?? "") + "  ▾"
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.listOpen = !root.listOpen
        }
    }

    Rectangle {
        anchors.top: chip.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: chip.horizontalCenter
        visible: root.listOpen
        width: 200
        height: list.implicitHeight + 8
        radius: 12
        color: Theme.surface

        Column {
            id: list
            anchors.centerIn: parent
            width: parent.width - 8

            Repeater {
                model: Media.players

                Rectangle {
                    required property var modelData
                    width: list.width
                    height: 32
                    radius: 8
                    color: hover.containsMouse ? Theme.overlay : "transparent"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        text: parent.modelData.identity + (parent.modelData === Media.player ? "  ✓" : "")
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(13)
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            Media.pickPlayer(parent.modelData.dbusName);
                            root.listOpen = false;
                        }
                    }
                }
            }
        }
    }
}
