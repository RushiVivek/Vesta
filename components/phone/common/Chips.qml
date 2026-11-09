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

        ModeFrame {
            id: chip
            required property var modelData
            readonly property bool on: root.current === modelData.id
            role: "control"
            active: on
            width: label.implicitWidth + 22
            height: 30
            radius: 15
            borderWidth: 0
            color: on ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)
            textColor: on ? Theme.onAccent : "white"

            Text {
                id: label
                anchors.centerIn: parent
                text: chip.modelData.name
                color: chip.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
                font.capitalization: chip.capitalization
                font.weight: chip.strong ? Font.ExtraBold : Font.Normal
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(chip.modelData.id)
            }
        }
    }
}
