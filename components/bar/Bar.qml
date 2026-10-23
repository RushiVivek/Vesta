import QtQuick
import Quickshell
import qs.core

// The bar window for one monitor: workspaces on the left, clock and media
// in the middle, tray and indicators on the right.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 36
    // The background is drawn inside the ModeSurface so modes can animate
    // the whole bar, background included.
    color: "transparent"

    ModeSurface {
        anchors.fill: parent
        kind: "bar"

        Rectangle {
            anchors.fill: parent
            color: Theme.base
        }

        WorkspacePills {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacing
            anchors.verticalCenter: parent.verticalCenter
            monitor: bar.modelData.name
        }

        Row {
            anchors.centerIn: parent
            spacing: Theme.spacing * 2

            Clock {}
            MediaChip {}
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing * 2

            Tray {
                barWindow: bar
            }
            Bell {}
            Indicators {}
        }
    }
}
