import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The notification history, at the right next to the bar's edge (top or bottom).
// Closes on Esc or a click anywhere else.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: linger.active
    // Opens from the bar's edge; at the top when there is no bar.
    readonly property bool atBottom: Registry.components.includes("bar") && Settings.barPosition === "bottom"
    anchors.top: !atBottom
    anchors.bottom: atBottom
    anchors.right: true
    margins.top: 4
    margins.bottom: 4
    margins.right: Theme.spacing
    // Cards are 380 wide; a mode's shadow (the frame's inset) adds to that.
    implicitWidth: 400 + frame.inset
    implicitHeight: Math.min(header.height + Theme.spacing + Math.max(list.contentHeight, 60) + 24 + frame.inset, screen.height * 0.6)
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
        anchors.fill: parent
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
