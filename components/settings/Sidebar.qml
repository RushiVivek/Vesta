import QtQuick
import qs.core

// The list of pages down the left. `entries` is [{ id, name, icon, shown }];
// the ones not shown are left out.
Column {
    id: root

    property var entries: []
    property string current
    signal picked(string id)

    spacing: 2

    Repeater {
        model: root.entries.filter(e => e.shown)

        Rectangle {
            required property var modelData
            readonly property bool chosen: modelData.id === root.current
            width: root.width
            height: 34
            radius: Theme.radius - 3
            color: chosen ? Theme.accent : mouse.containsMouse ? Theme.surface : "transparent"

            Text {
                id: glyph
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: parent.modelData.icon
                color: parent.chosen ? Theme.onAccent : Theme.subtext
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            Text {
                anchors.left: glyph.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: parent.modelData.name
                color: parent.chosen ? Theme.onAccent : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(parent.modelData.id)
            }
        }
    }
}
