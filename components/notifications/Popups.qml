import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// Notification popups, top-center on the monitor you're using. The window
// only takes clicks where cards are, so it never blocks what's under it.
// Its size is fixed: a layer surface that resizes as cards come and go
// gets drawn at the old size for a frame, so a new card flashed mid-screen.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped while the last popup plays its exit.
    visible: linger.active
    anchors.top: true
    margins.top: 8
    implicitWidth: 380
    implicitHeight: screen ? Math.round(screen.height * 0.8) : 800
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    // The list is exactly as tall as the cards, so this is "only the cards".
    // (Not list.contentItem: laid out bottom to top, the cards sit outside
    // its rectangle, and no click reached them.)
    mask: Region { item: list }

    Linger {
        id: linger
        when: Notifs.anyPopping
    }

    // Newest on top: the model is oldest first, so lay it out bottom to top.
    // Every live notification has a delegate; only popping ones take space
    // (spacing lives inside each delegate so hidden ones leave no gap).
    ListView {
        id: list
        width: parent.width
        height: contentHeight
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
            // Starts at 0 even for a popup born showing, so it grows in and
            // the others slide to make room instead of jumping (a starting
            // value is never animated).
            property bool open: false
            Component.onCompleted: open = Qt.binding(() => shown)
            height: open ? card.implicitHeight + Theme.spacing : 0
            Behavior on height {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            Card {
                id: card
                entry: popup.modelData
            }

            // Left: run the action. Right: dismiss it for good.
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
                onTriggered: Notifs.hide(popup.key)
            }
        }
    }
}
