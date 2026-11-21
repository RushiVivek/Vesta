import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../core/lib/place.js" as Place

// Notification popups, where Settings puts them, on the monitor you're
// using. The window only takes clicks where cards are, so it never blocks
// what's under it.
// It covers the whole screen (a size that never changes: a layer surface
// that resizes as cards come and go gets drawn at the old size for a frame,
// so a new card flashed mid-screen), and a mode may draw around the cards
// (a web holding each one up).
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped while the last popup plays its exit.
    visible: linger.active
    // "top-center", "bottom-right", ...: the edge, then the side.
    readonly property bool atBottom: Settings.notifPosition.startsWith("bottom")
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    // The column the cards stack in: 380 wide, 80% of the screen tall.
    readonly property var place: Place.rect(width, height, {
        top: !atBottom, bottom: atBottom,
        left: Settings.notifPosition.endsWith("left"), right: Settings.notifPosition.endsWith("right"),
        mt: 8, mb: 8, ml: 8, mr: 8, w: 380, h: Math.round(height * 0.8)
    })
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

    // Newest nearest the screen edge: the model is oldest first, so at the
    // top lay it out bottom to top, at the bottom top-down.
    // Every live notification has a delegate; only popping ones take space
    // (spacing lives inside each delegate so hidden ones leave no gap).
    Item {
        id: column
        x: root.place.x
        y: root.place.y
        width: root.place.w
        height: root.place.h
    }

    ListView {
        id: list
        x: column.x
        width: column.width
        height: contentHeight
        // Stuck to the edge the popups come from (the column is taller).
        anchors.top: root.atBottom ? undefined : column.top
        anchors.bottom: root.atBottom ? column.bottom : undefined
        interactive: false
        verticalLayoutDirection: root.atBottom ? ListView.TopToBottom : ListView.BottomToTop
        model: Notifs.popups

        delegate: ModeSurface {
            id: popup

            required property var modelData
            readonly property string key: modelData ? Notifs.keyOf(modelData) : ""
            kind: "popup"
            shown: Notifs.isPopping(key)
            // Why it left and whether it's urgent, for the mode's motion.
            reason: Notifs.leftBy[key] ?? ""
            urgent: modelData ? Notifs.isCritical(modelData) : false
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
                // An urgent one may have a figure clinging to its side
                // (Spider-Man): the text wraps short of him.
                insetLeft: popup.urgent ? Math.ceil(popup.cover.left) : 0
                insetRight: popup.urgent ? Math.ceil(popup.cover.right) : 0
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
