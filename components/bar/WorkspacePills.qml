import QtQuick
import qs.core
import qs.services

// This monitor's workspaces. The active one is a wide accent pill; ones
// with windows are brighter than empty ones. Click to go there.
Row {
    id: root

    required property string monitor
    spacing: 6

    Repeater {
        model: Workspaces.forMonitor(root.monitor)

        Rectangle {
            required property var modelData

            width: modelData.active ? 28 : 18
            height: 18
            radius: height / 2
            color: modelData.active ? Theme.accent : modelData.occupied ? Theme.overlay : Theme.surface

            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Label {
                anchors.centerIn: parent
                text: parent.modelData.id
                font.pixelSize: 11
                color: parent.modelData.active ? Theme.onAccent : Theme.subtext
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Workspaces.focus(parent.modelData.id)
            }
        }
    }
}
