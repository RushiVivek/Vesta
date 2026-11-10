import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../core/lib/place.js" as Place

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
    // The whole screen, taking clicks only on the panel: a mode may draw
    // around it (a web holding it up). It draws over space other panels keep
    // for themselves (the pinned phone), just clear of the bar.
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region { item: QuickSettings.open ? surface : null }
    // Where the panel sits: at the right, by the bar's edge (plus the mode's
    // gap, room for a web).
    readonly property int gap: barGap + 4 + (Mode.style("hangGap") ?? 0)
    readonly property var place: Place.rect(width, height, {
        top: !atBottom, bottom: atBottom, right: true,
        mt: gap, mb: gap, mr: Theme.spacing,
        w: 360, h: Math.min(content.implicitHeight + 28 + body.inset, screen.height * 0.85)
    })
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
        id: surface
        x: root.place.x
        y: root.place.y
        width: root.place.w
        height: root.place.h
        kind: "panel"
        shown: QuickSettings.open

        ModeFrame {
            id: body
            role: "panel"
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay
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
                // Clear of a mode's shadow too (the frame's inset).
                width: parent.width - 28 - body.inset
                spacing: Theme.spacing * 1.5

                Item {
                    width: parent.width
                    height: 20

                    ModeTitle {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Quick settings"
                        pixelSize: 14
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDate(new Date(), "ddd, MMM d")
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(12)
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
