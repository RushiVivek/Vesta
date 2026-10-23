import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Caffeine's idle inhibitor. An inhibitor belongs to a window that is on
// screen, and the panel isn't always open, so this is a 1×1 invisible,
// click-through window that's always there.
PanelWindow {
    id: root

    anchors.top: true
    anchors.left: true
    implicitWidth: 1
    implicitHeight: 1
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-caffeine"
    WlrLayershell.layer: WlrLayer.Background
    color: "transparent"
    mask: Region {}

    IdleInhibitor {
        window: root
        enabled: Caffeine.on
    }
}
