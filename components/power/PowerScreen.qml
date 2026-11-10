import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/power.js" as P

// The power screen: a ring of actions in the middle of the focused monitor,
// over a dimmed desktop. Nothing runs on a single press: an action runs once
// it has been held for Settings.powerHold seconds (its outline fills up
// meanwhile), and letting go early cancels. Hold its letter, Enter on the
// option picked with the arrow keys, or the mouse button on it. Esc or a
// click on the dim closes.
PanelWindow {
    id: root

    // Selected action (index into P.ACTIONS), -1 for none.
    property int selected: -1
    // What is holding: "" (nothing), "mouse", or the held key's code.
    property var holder: ""
    readonly property bool holding: holder !== ""

    function startHold(index: int, by) {
        if (index < 0 || holding)
            return;
        selected = index;
        holder = by;
        fill.restart();
    }

    function cancelHold() {
        holder = "";
        fill.stop();
        ring.progress = 0;
    }

    function run(index: int) {
        const id = P.ACTIONS[index].id;
        cancelHold();
        PowerPanel.close();
        if (id === "lock")
            Session.lock();
        else if (id === "suspend" || id === "hibernate")
            Session.sleep(id);
        else
            Session.end(id);
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: PowerPanel.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: PowerPanel.open
    }

    // A click on another monitor clears the grab and closes it.
    HyprlandFocusGrab {
        windows: [root]
        // Only once the keyboard is back: started on a window still mapped
        // from its exit, Hyprland clears it at once (and it closed again).
        active: PowerPanel.open && keys.Window.active
        onCleared: PowerPanel.close()
    }

    // Every opening starts fresh: nothing selected, nothing held.
    Connections {
        target: PowerPanel
        function onOpenChanged() {
            root.cancelHold();
            if (PowerPanel.open) {
                root.selected = -1;
                keys.forceActiveFocus();
            }
        }
    }

    ModeSurface {
        anchors.fill: parent
        kind: "power"
        shown: PowerPanel.open

        ModeFrame {
            id: keys
            role: "scrim"
            radius: 0
            borderWidth: 0
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.5)
            focus: true

            Keys.onPressed: event => {
                event.accepted = true;
                if (event.isAutoRepeat)
                    return;
                if (event.key === Qt.Key_Escape)
                    PowerPanel.close();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                    root.startHold(root.selected, event.key);
                else if (root.holding)
                    return;
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                    root.selected = P.step(root.selected, 1);
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
                    root.selected = P.step(root.selected, -1);
                else if (event.key === Qt.Key_Down)
                    root.selected = P.vertical(root.selected, 1);
                else if (event.key === Qt.Key_Up)
                    root.selected = P.vertical(root.selected, -1);
                else
                    root.startHold(P.indexForKey(event.text), event.key);
            }
            Keys.onReleased: event => {
                event.accepted = true;
                if (!event.isAutoRepeat && event.key === root.holder)
                    root.cancelHold();
            }

            // A click on the dim (not on the ring) closes.
            MouseArea {
                anchors.fill: parent
                onClicked: PowerPanel.close()
            }

            Ring {
                id: ring
                anchors.centerIn: parent
                selected: root.selected
                holding: root.holding
                onHovered: index => {
                    if (!root.holding)
                        root.selected = index;
                }
                onPressed: index => root.startHold(index, "mouse")
                onReleased: {
                    if (root.holder === "mouse")
                        root.cancelHold();
                }
            }
        }
    }

    // The hold: fills the selected option's outline, and runs it when full.
    NumberAnimation {
        id: fill
        target: ring
        property: "progress"
        from: 0
        to: 1
        duration: P.holdMs(Settings.powerHold)
        onFinished: {
            if (root.holding)
                root.run(root.selected);
        }
    }
}
