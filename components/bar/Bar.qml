import QtQuick
import Quickshell
import qs.core

// The bar window for one monitor: workspaces on the left, clock and media
// in the middle, tray and indicators on the right.
PanelWindow {
    id: bar

    required property var modelData
    // True when the Settings window hid this item ("media", "tray", "bell",
    // "indicators"). A hand-edited barHidden that isn't a list hides nothing.
    function hides(name) {
        return Array.isArray(Settings.barHidden) && Settings.barHidden.indexOf(name) >= 0;
    }
    screen: modelData

    // The bar's edge comes from Settings.
    anchors {
        top: Settings.barPosition !== "bottom"
        bottom: Settings.barPosition === "bottom"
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
            MediaChip {
                visible: !bar.hides("media")
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing * 2

            Tray {
                barWindow: bar
                visible: !bar.hides("tray")
            }
            Bell {
                visible: !bar.hides("bell")
            }
            Indicators {
                visible: !bar.hides("indicators")
            }
        }
    }
}
