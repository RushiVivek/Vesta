import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// The Alt+Tab window switcher's window and drawing. What it does (the list,
// the pick, the keys, the switch) is AltTabControl. Hyprland's ALT+TAB bind
// opens it over IPC. The window maps at once, see-through and with nothing
// drawn, only to take the keyboard and hear Alt being released; the popup is
// drawn only if Alt is still held 150 ms later. So a quick tap goes straight
// back to the previous window without anything ever showing.
PanelWindow {
    id: root

    readonly property bool open: control.open
    // The popup is drawn (Alt held past the delay).
    property bool showing: false
    // The popup's items exist. Made when it first shows, kept through its
    // exit, dropped once the window is gone, so each opening takes fresh
    // pictures.
    property bool drawn: false
    onDrawnChanged: sync()

    // The monitor it's on (Main.qml keeps hidden windows drawing there).
    readonly property string monitor: control.monitorName

    // Called over IPC (Main.qml).
    function next() {
        control.next();
    }
    function back() {
        control.back();
    }

    AltTabControl {
        id: control
        onStarting: root.drawn = false
        onStarted: {
            keys.forceActiveFocus();
            delay.restart();
        }
        onAddressesChanged: root.sync()
        onIndexChanged: root.reveal()
    }

    // Scrolls the row to the picked one, once the items for it exist.
    function reveal() {
        Qt.callLater(() => {
            if (control.index < items.count)
                row.positionViewAtIndex(control.index, ListView.Contain);
        });
    }

    // The items, kept in a ListModel synced by hand: a JS array model would
    // rebuild every item (and retake every picture) whenever a window
    // closes.
    ListModel {
        id: items
    }

    function sync() {
        const next = drawn ? control.addresses : [];
        for (let i = items.count - 1; i >= 0; i--)
            if (next.indexOf(items.get(i).address) < 0)
                items.remove(i);
        for (let i = 0; i < next.length; i++) {
            if (i < items.count && items.get(i).address === next[i])
                continue;
            let at = -1;
            for (let j = i + 1; j < items.count && at < 0; j++)
                if (items.get(j).address === next[i])
                    at = j;
            if (at >= 0)
                items.move(at, i, 1);
            else
                items.insert(i, { address: next[i] });
        }
    }

    function windowOf(address: string): var {
        return Windows.list.find(w => w.address === address) ?? null;
    }

    // Alt still held this long after the press: draw the popup.
    Timer {
        id: delay
        interval: 150
        onTriggered: {
            if (!root.open)
                return;
            root.drawn = true;
            root.showing = true;
        }
    }

    // Closed (picked, cancelled, or another view opened): nothing more to
    // draw.
    onOpenChanged: {
        if (!open) {
            delay.stop();
            showing = false;
        }
    }

    // ── the window ──

    screen: Quickshell.screens.find(s => s.name === control.monitorName) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vesta-alttab"
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // Only the popup takes the pointer, and only while it's drawn; before
    // that the window is see-through to clicks as well.
    mask: root.showing ? popupInput : noInput
    Region {
        id: popupInput
        item: body
    }
    Region {
        id: noInput
    }

    Linger {
        id: linger
        when: root.open
        // Outlasts the panel exit (120 ms at speed 1).
        duration: Math.ceil(160 / Math.max(0.5, Math.min(2, Settings.motionSpeed)))
        onActiveChanged: {
            if (!active)
                root.drawn = false;
        }
    }

    // ── sizes ──

    // Pictures the shape of the screen, about a seventh of its height.
    readonly property real thumbH: Math.round(Math.min(160, height * 0.15))
    readonly property real thumbW: Math.round(thumbH * width / Math.max(1, height))
    readonly property real itemW: thumbW + 20
    readonly property real itemH: thumbH + 50
    readonly property real itemGap: 6
    readonly property real rowW: Math.min(Math.max(1, control.addresses.length) * (itemW + itemGap) - itemGap, width * 0.9)

    Item {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => control.key(event)
        Keys.onReleased: event => control.keyReleased(event)

        ModeSurface {
            anchors.centerIn: parent
            width: body.width
            height: body.height
            kind: "switcher"
            shown: root.showing

            ModeFrame {
                id: body
                role: "panel"
                // The frame's inset keeps the row clear of a mode's shadow.
                width: root.rowW + 32 + inset
                height: root.itemH + 32 + inset
                radius: Theme.radius
                color: Theme.base
                borderWidth: 1
                borderColor: Theme.overlay

                ListView {
                    id: row
                    x: 16
                    y: 16
                    width: root.rowW
                    height: root.itemH
                    orientation: ListView.Horizontal
                    spacing: root.itemGap
                    clip: true
                    model: items
                    // Keep the picked one in view.
                    onCountChanged: root.reveal()

                    delegate: SwitcherItem {
                        required property int index
                        required property string address
                        window: root.windowOf(address)
                        selected: index === control.index
                        // Live on screen; hidden ones are fresh stills (they keep
                        // drawing while it shows, see LiveHidden).
                        live: (window?.workspace ?? 0) === control.activeId && (window?.shown ?? false)
                        poll: 100
                        thumbW: root.thumbW
                        thumbH: root.thumbH
                        onClicked: {
                            control.index = index;
                            control.release();
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: control.addresses.length === 0
                    text: control.scope === "workspace" ? "No windows on this workspace" : "No windows on this screen"
                    color: Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(13)
                }
            }
        }
    }
}
