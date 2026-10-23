import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// Notification popups, top-center on the monitor you're using. The window
// only takes clicks where cards are, so it never blocks what's under it.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifs.anyPopping
    anchors.top: true
    margins.top: 8
    implicitWidth: 380
    implicitHeight: Math.max(1, list.contentHeight)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    mask: Region { item: list.contentItem }

    // Newest on top: the model is oldest first, so lay it out bottom to top.
    // Every live notification has a delegate; only popping ones take space
    // (spacing lives inside each delegate so hidden ones leave no gap).
    ListView {
        id: list
        anchors.fill: parent
        interactive: false
        verticalLayoutDirection: ListView.BottomToTop
        model: Notifs.popups

        delegate: ModeSurface {
            id: popup

            required property var modelData
            readonly property string key: modelData ? Notifs.keyOf(modelData) : ""
            kind: "popup"
            shown: Notifs.isPopping(key)
            width: card.width
            height: shown ? card.implicitHeight + Theme.spacing : 0

            Card {
                id: card
                entry: popup.modelData
            }

            // Left: run the action. Right: dismiss.
            MouseArea {
                id: mouse
                anchors.fill: card
                enabled: popup.shown
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    if (event.button === Qt.RightButton)
                        Notifs.dismiss(popup.key);
                    else
                        Notifs.invoke(popup.key);
                }
            }

            // Counts down only while the mouse is away, so a popup you're
            // reading doesn't vanish under the cursor.
            Timer {
                readonly property int timeout: Notifs.popupTimeout(popup.modelData)
                interval: timeout
                running: popup.shown && timeout > 0 && !mouse.containsMouse
                onTriggered: Notifs.dismiss(popup.key)
            }
        }
    }
}
