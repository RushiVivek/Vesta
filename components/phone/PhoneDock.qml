import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The pinned phone on the right edge. Windows shrink to make room. It never
// takes the keyboard by itself: only when clicked or called by a key
// (PhonePanel.focused), and a click anywhere else gives it back.
PanelWindow {
    id: root

    readonly property bool focused: PhonePanel.focused && !PhonePanel.waiting

    screen: Quickshell.screens.find(s => s.name === PhonePanel.dockScreen) ?? Quickshell.screens[0]
    visible: PhonePanel.docked
    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    implicitWidth: 400 + 2 * 12
    exclusiveZone: implicitWidth
    WlrLayershell.namespace: "vesta-phone-dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    color: "transparent"

    HyprlandFocusGrab {
        windows: [root]
        active: root.focused
        onCleared: PhonePanel.close()
    }

    onFocusedChanged: if (focused)
        body.takeFocus()

    PhoneBody {
        id: body
        anchors.fill: parent
        anchors.margins: 12
        docked: true
        live: PhonePanel.docked
    }

    // A click on the phone while it doesn't hold the keyboard: it now does
    // (Hyprland gives an OnDemand layer the keyboard on a click), so
    // PhonePanel must know, to give it back later. Above the phone so it
    // sees the press first; a handler only watches, so the press still
    // reaches the button or app underneath.
    Item {
        anchors.fill: body
        z: 1

        TapHandler {
            gesturePolicy: TapHandler.DragThreshold
            onPressedChanged: if (pressed && !PhonePanel.focused)
                PhonePanel.show(PhonePanel.app)
        }
    }
}
