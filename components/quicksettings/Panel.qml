import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// Quick settings, at the right next to the bar's edge (top or bottom). Closes
// on Esc or a click anywhere else. Its body is one page at a time: the main
// page, or the Wi-Fi / Bluetooth list.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: linger.active
    // Opens from the bar's edge; at the top when there is no bar.
    readonly property bool atBottom: Registry.components.includes("bar") && Settings.barPosition === "bottom"
    readonly property int barGap: Registry.components.includes("bar") ? Theme.barHeight : 0
    anchors.top: !atBottom
    anchors.bottom: atBottom
    anchors.right: true
    // Draws over space other panels keep for themselves (the pinned phone),
    // just clear of the bar.
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    margins.top: barGap + 4
    margins.bottom: barGap + 4
    margins.right: Theme.spacing
    implicitWidth: 360
    implicitHeight: Math.min(content.implicitHeight + 28, screen.height * 0.85)
    WlrLayershell.namespace: "vesta-quicksettings"
    WlrLayershell.keyboardFocus: QuickSettings.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: QuickSettings.open
    }

    // A click outside any of the grab's windows clears it: that's "click
    // outside to close".
    HyprlandFocusGrab {
        windows: [root]
        active: QuickSettings.open
        onCleared: QuickSettings.close()
    }

    ModeSurface {
        anchors.fill: parent
        kind: "panel"
        shown: QuickSettings.open

        Rectangle {
            id: body
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            border.width: 1
            border.color: Theme.overlay
            focus: true
            Keys.onEscapePressed: QuickSettings.close()

            // A password field takes the focus from here, and when its page
            // goes the focus would go with it and Esc would stop working.
            // Take it back on every open and page change.
            Connections {
                target: QuickSettings
                function onOpenChanged() {
                    if (QuickSettings.open)
                        body.forceActiveFocus();
                }
                function onViewChanged() {
                    body.forceActiveFocus();
                }
            }

            Column {
                id: content
                x: 14
                y: 14
                width: parent.width - 28
                spacing: Theme.spacing * 1.5

                Item {
                    width: parent.width
                    height: 20

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Quick settings"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDate(new Date(), "ddd, MMM d")
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }

                // Pages are filled in by MainPage, WifiList and BluetoothList.
                Loader {
                    width: parent.width
                    sourceComponent: QuickSettings.view === "wifi" ? wifiPage : QuickSettings.view === "bluetooth" ? bluetoothPage : QuickSettings.view === "awake" ? awakePage : mainPage
                }
            }
        }
    }

    Component {
        id: mainPage
        MainPage {}
    }
    Component {
        id: wifiPage
        WifiList {}
    }
    Component {
        id: bluetoothPage
        BluetoothList {}
    }
    Component {
        id: awakePage
        StayAwakePage {}
    }
}
