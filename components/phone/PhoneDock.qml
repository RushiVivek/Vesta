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

    // Set a moment after the phone asks for the keyboard outright: a grab
    // started in the same instant as that switch is cleared by Hyprland at
    // once (when a click had already given the phone the keyboard, the two
    // happened together).
    property bool settled: false
    Timer {
        id: settle
        interval: 120
        onTriggered: root.settled = true
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.wantsKeys && root.active && root.settled
        onCleared: PhonePanel.close()
    }

    onWantsKeysChanged: {
        settled = false;
        if (wantsKeys) {
            settle.restart();
            body.takeFocus();
        }
    }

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
