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

        ModeFrame {
            id: tab
            required property var modelData
            readonly property bool on: root.current === modelData.id
            role: "control"
            active: on
            width: label.implicitWidth + 24
            height: 32
            radius: 16
            borderWidth: 0
            color: on ? Qt.rgba(1, 1, 1, 0.22) : "transparent"
            textColor: on ? "white" : Qt.rgba(1, 1, 1, 0.65)

            Text {
                id: label
                anchors.centerIn: parent
                text: tab.modelData.name
                color: tab.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                font.capitalization: tab.capitalization
                font.weight: tab.strong ? Font.ExtraBold : tab.on ? Font.DemiBold : Font.Normal
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(tab.modelData.id)
            }
        }
    }
}
