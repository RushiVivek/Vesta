import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The notification history, dropping down at the top right under the bar.
// Closes on Esc or a click anywhere else.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: Notifs.historyOpen || linger.running
    anchors.top: true
    anchors.right: true
    margins.top: 4
    margins.right: Theme.spacing
    implicitWidth: 400
    implicitHeight: Math.min(header.height + Theme.spacing + Math.max(list.contentHeight, 60) + 24, screen.height * 0.6)
    WlrLayershell.namespace: "vesta-history"
    WlrLayershell.keyboardFocus: Notifs.historyOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    Timer {
        id: linger
        interval: 250
    }
    Connections {
        target: Notifs
        function onHistoryOpenChanged() {
            if (!Notifs.historyOpen)
                linger.restart();
        }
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

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            border.width: 1
            border.color: Theme.overlay
            focus: true
            Keys.onEscapePressed: Notifs.closeHistory()

            Item {
                id: header
                x: 12
                y: 12
                width: parent.width - 24
                height: 24

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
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
                        font.pixelSize: 12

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
                width: parent.width - 20
                height: parent.height - y - 12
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
                font.pixelSize: 12
            }
        }
    }
}
