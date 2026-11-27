import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The phone in the middle of the focused monitor, over a dimmed desktop. It
// holds the keyboard while open; a click on the dim (or on another monitor)
// closes it.
PanelWindow {
    id: root

    readonly property bool open: PhonePanel.showing

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-phone"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: root.open
        onActiveChanged: PhonePanel.centreDrawn = active
    }

    HyprlandFocusGrab {
        windows: [root]
        // Only once the keyboard is back: started on a window still mapped
        // from its exit, Hyprland clears it at once (and it closed again).
        active: root.open && body.Window.active
        onCleared: PhonePanel.close()
    }

    onOpenChanged: if (open)
        body.takeFocus()

    ModeSurface {
        anchors.fill: parent
        kind: "phone"
        shown: root.open
        reason: PhonePanel.centreReason
        body: body

        ModeFrame {
            role: "scrim"
            radius: 0
            borderWidth: 0
            width: root.width
            height: root.height
            color: Qt.rgba(0, 0, 0, 0.5)

            MouseArea {
                anchors.fill: parent
                onClicked: PhonePanel.close()
            }

            PhoneBody {
                id: body
                anchors.centerIn: parent
                width: 400
                height: Math.min(parent.height - 48, 400 * 19.5 / 9)
                docked: false
                live: linger.active
            }
        }
    }
}
