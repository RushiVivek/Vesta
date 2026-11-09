import QtQuick
import qs.core
import qs.services

// This monitor's workspaces. The active one is wider; the mode's pill
// frame shows which is active and which have windows (Normal: an accent
// pill, brighter ones with windows). Click to go there.
Row {
    id: root

    required property string monitor
    spacing: 6

    Repeater {
        model: Workspaces.forMonitor(root.monitor)

        ModeFrame {
            id: pill
            required property var modelData

            role: "pill"
            active: modelData.active
            filled: modelData.occupied
            width: modelData.active ? 28 : 18
            height: 18
            radius: height / 2
            color: modelData.active ? Theme.accent : modelData.occupied ? Theme.overlay : Theme.surface
            borderWidth: 0
            textColor: modelData.active ? Theme.onAccent : Theme.subtext

            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Label {
                anchors.centerIn: parent
                text: pill.modelData.id
                font.pixelSize: Theme.body(11)
                color: pill.foreground
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Workspaces.focus(pill.modelData.id)
            }
        }
    }
}
