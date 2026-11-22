import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/barlayout.js" as B

// The bar window for one monitor. Which items sit left, center and right,
// and in what order, comes from Settings (barLayout); by default Vesta's
// icon and workspaces on the left, clock and media in the middle, tray, bell
// and indicators on the right.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    readonly property var layout: B.normalize(Settings.barLayout, Settings.barHidden)

    // The bar's edge comes from Settings.
    anchors {
        top: Settings.barPosition !== "bottom"
        bottom: Settings.barPosition === "bottom"
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    // The background is drawn inside the ModeSurface so modes can animate
    // the whole bar, background included.
    color: "transparent"

    ModeSurface {
        anchors.fill: parent
        kind: "bar"

        ModeFrame {
            anchors.fill: parent
            role: "bar"
            radius: 0
            color: Theme.base
            borderWidth: 0
        }

        Zone {
            names: bar.layout.left
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacing
        }
        Zone {
            names: bar.layout.center
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Zone {
            names: bar.layout.right
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing
        }
    }

    // While the system monitor is open, a left click on the bar only closes
    // it (no workspace switch behind it). Right clicks go on through, so a
    // tray icon's menu opens over it.
    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: SysmonPanel.open
        acceptedButtons: Qt.LeftButton
        onPressed: SysmonPanel.close()
    }

    // One side of the bar: its items, in order.
    component Zone: Row {
        property var names: []
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing * 2

        Repeater {
            model: parent.names

            Loader {
                required property string modelData
                anchors.verticalCenter: parent?.verticalCenter
                sourceComponent: ({
                    vesta: vesta, workspaces: workspaces, clock: clock, media: media,
                    tray: tray, bell: bell, indicators: indicators
                })[modelData] ?? null
            }
        }
    }

    Component {
        id: vesta
        VestaButton {}
    }
    Component {
        id: workspaces
        WorkspacePills {
            monitor: bar.modelData.name
        }
    }
    Component {
        id: clock
        Clock {}
    }
    Component {
        id: media
        MediaChip {}
    }
    Component {
        id: tray
        Tray {
            barWindow: bar
        }
    }
    Component {
        id: bell
        Bell {}
    }
    Component {
        id: indicators
        Indicators {}
    }
}
