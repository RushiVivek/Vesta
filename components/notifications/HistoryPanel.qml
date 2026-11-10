import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../core/lib/place.js" as Place

// The notification history, at the right next to the bar's edge (top or bottom).
// Closes on Esc or a click anywhere else.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: linger.active
    // Opens from the bar's edge; at the top when there is no bar.
    readonly property bool atBottom: Registry.components.includes("bar") && Settings.barPosition === "bottom"
    // The whole screen, taking clicks only on the panel: a mode may draw
    // around it (a web holding it up).
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: Notifs.historyOpen ? surface : null }
    // The space other panels leave (the bar, a docked phone): Hyprland's
    // reserved edges, asked again on every open; the bar alone until known.
    readonly property int barGap: Registry.components.includes("bar") ? Theme.barHeight : 0
    readonly property var reserved: Hyprland.monitors.values.find(m => m.name === screen?.name)?.lastIpcObject?.reserved
        ?? [0, atBottom ? 0 : barGap, 0, atBottom ? barGap : 0]
    Connections {
        target: Notifs
        function onHistoryOpenChanged() {
            if (Notifs.historyOpen)
                Hyprland.refreshMonitors();
        }
    }
    // At the right of that space by the bar's edge (plus the mode's gap).
    // Cards are 380 wide; a mode's shadow (the frame's inset) adds to that.
    readonly property int gap: 4 + (Mode.style("hangGap") ?? 0)
    readonly property var usable: Place.usable(width, height, reserved)
    readonly property var place: {
        const r = Place.rect(usable.w, usable.h, {
            top: !atBottom, bottom: atBottom, right: true,
            mt: gap, mb: gap, mr: Theme.spacing,
            w: 400 + frame.inset,
            h: Math.min(header.height + Theme.spacing + Math.max(list.contentHeight, 60) + 24 + frame.inset, screen.height * 0.6)
        });
        return { x: usable.x + r.x, y: usable.y + r.y, w: r.w, h: r.h };
    }
    WlrLayershell.namespace: "vesta-history"
    WlrLayershell.keyboardFocus: Notifs.historyOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: Notifs.historyOpen
    }

    // A click outside any of the grab's windows clears it: that's "click
    // outside to close".
    HyprlandFocusGrab {
        windows: [root]
        active: Notifs.historyOpen
        onCleared: Notifs.closeHistory()
    }

    ModeSurface {
        id: surface
        x: root.place.x
        y: root.place.y
        width: root.place.w
        height: root.place.h
        kind: "panel"
        shown: Notifs.historyOpen

        ModeFrame {
            id: frame
            role: "panel"
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay
            focus: true
            Keys.onEscapePressed: Notifs.closeHistory()

            Item {
                id: header
                x: 12
                y: 12
                // Clear of a mode's shadow too (the frame's inset).
                width: parent.width - 24 - frame.inset
                height: 24

                ModeTitle {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    pixelSize: 14
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14

                    // Do-not-disturb: a crossed-out bell while on.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String.fromCodePoint(Notifs.dnd ? 0xF009B : 0xF009A)
                        color: Notifs.dnd ? Theme.accent : Theme.subtext
                        font.family: Theme.iconFont
                        font.pixelSize: 16

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.toggleDnd()
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Notifs.history.length > 0
                        text: "Clear all"
                        color: clear.containsMouse ? Theme.text : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(12)

                        MouseArea {
                            id: clear
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.clearHistory()
                        }
                    }
                }
            }

            ListView {
                id: list
                x: 10
                y: header.y + header.height + Theme.spacing
                width: parent.width - 20 - frame.inset
                height: parent.height - y - 12 - frame.inset
                clip: true
                spacing: 6
                model: Notifs.history
                delegate: HistoryItem {}
            }

            Text {
                anchors.centerIn: list
                visible: Notifs.history.length === 0
                text: "No notifications"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
            }
        }
    }
}
