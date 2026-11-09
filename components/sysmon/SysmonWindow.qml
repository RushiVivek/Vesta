import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The system monitor: a rounded panel in the middle of the focused monitor,
// over a dimmed desktop, with the Apps and Hardware pages. Tab / Shift+Tab
// switch page; Esc closes (the Apps page uses it first to clear its search);
// a click on the dim, or on another monitor, closes.
PanelWindow {
    id: root

    readonly property bool open: SysmonPanel.showing

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-sysmon"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: root.open
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.open
        onCleared: SysmonPanel.close()
    }

    // The Apps page types into its search field; the Hardware page has no
    // field, so the window takes the keys (Tab, Esc).
    function focusPage() {
        if (SysmonPanel.page === "apps")
            apps.focusInput();
        else
            keys.forceActiveFocus();
    }
    onOpenChanged: if (open)
        focusPage()
    Connections {
        target: SysmonPanel
        function onPageChanged() {
            root.focusPage();
        }
    }

    ModeSurface {
        anchors.fill: parent
        kind: "sysmon"
        shown: root.open

        ModeFrame {
            id: keys
            role: "scrim"
            radius: 0
            borderWidth: 0
            width: root.width
            height: root.height
            color: Qt.rgba(0, 0, 0, 0.5)
            focus: true

            // Keys a page leaves alone end up here.
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                    SysmonPanel.page = SysmonPanel.page === "apps" ? "hardware" : "apps";
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    SysmonPanel.close();
                    event.accepted = true;
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: SysmonPanel.close()
            }

            ModeFrame {
                id: panel
                role: "panel"
                borderWidth: 0
                anchors.centerIn: parent
                width: Math.min(1100, parent.width - 96)
                height: parent.height - 96
                radius: Theme.radius * 2
                color: Theme.base

                // Clicks inside the panel don't reach the dim.
                MouseArea {
                    anchors.fill: parent
                }

                Tabs {
                    id: tabs
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.topMargin: 20
                }

                Item {
                    id: pages
                    anchors.top: tabs.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 20

                    AppsPage {
                        id: apps
                        anchors.fill: parent
                        visible: SysmonPanel.page === "apps"
                        shown: root.open && SysmonPanel.page === "apps"
                    }
                    HardwarePage {
                        anchors.fill: parent
                        visible: SysmonPanel.page === "hardware"
                        shown: root.open && SysmonPanel.page === "hardware"
                    }
                }
            }
        }
    }
}
