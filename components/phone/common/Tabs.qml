import QtQuick
import qs.core

// A row of pill tabs: the current one is filled. `model` is [{ id, name }].
Row {
    id: root

    property var model: []
    property string current: ""
    signal picked(string id)

    spacing: 6

    Repeater {
        model: root.model

        Rectangle {
            required property var modelData
            readonly property bool on: root.current === modelData.id
            width: label.implicitWidth + 24
            height: 32
            radius: 16
            color: on ? Qt.rgba(1, 1, 1, 0.22) : "transparent"

            Text {
                id: label
                anchors.centerIn: parent
                text: parent.modelData.name
                color: parent.on ? "white" : Qt.rgba(1, 1, 1, 0.65)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                font.weight: parent.on ? Font.DemiBold : Font.Normal
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(parent.modelData.id)
            }
        }
    }
}
