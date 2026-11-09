import QtQuick
import qs.core

// Pick one of a few, as a row of chips that wraps. `model` is [{ id, name }];
// `current` is the picked id.
Flow {
    id: root

    property var model: []
    property var current
    signal picked(var id)

    width: parent?.width ?? 0
    spacing: 6

    Repeater {
        model: root.model

        Rectangle {
            required property var modelData
            readonly property bool on: root.current === modelData.id
            width: label.implicitWidth + 22
            height: 30
            radius: 15
            color: on ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)

            Text {
                id: label
                anchors.centerIn: parent
                text: parent.modelData.name
                color: parent.on ? Theme.onAccent : "white"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(parent.modelData.id)
            }
        }
    }
}
