import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The pinned phone on the right edge. Windows shrink to make room. It takes
// the keyboard only when clicked or called by a key (PhonePanel.focused),
// and a click anywhere else gives it back.
//
// While it has the keyboard it holds it outright, with a focus grab so a
// click elsewhere lets go. The grab starts only once the keyboard has
// actually arrived (`active`): started before that, Hyprland clears it at
// once, which undid every SUPER+A.
PanelWindow {
    id: root

    readonly property bool wantsKeys: PhonePanel.focused && !PhonePanel.waiting
    // Whether Hyprland gave this window the keyboard.
    readonly property bool active: body.Window.active

    screen: Quickshell.screens.find(s => s.name === PhonePanel.dockScreen) ?? Quickshell.screens[0]
    visible: PhonePanel.docked
    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    implicitWidth: 400 + 2 * 12
    exclusiveZone: implicitWidth
    WlrLayershell.namespace: "vesta-phone-dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: wantsKeys ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    color: "transparent"

    HyprlandFocusGrab {
        windows: [root]
        active: root.wantsKeys && root.active
        onCleared: PhonePanel.close()
    }

    onWantsKeysChanged: if (wantsKeys)
        body.takeFocus()

    // A click on the phone (on demand) gave it the keyboard: it now holds
    // it, so PhonePanel must know.
    onActiveChanged: if (active && !PhonePanel.focused)
        PhonePanel.show(PhonePanel.app)

    PhoneBody {
        id: body
        anchors.fill: parent
        anchors.margins: 12
        docked: true
        live: PhonePanel.docked
    }
}
