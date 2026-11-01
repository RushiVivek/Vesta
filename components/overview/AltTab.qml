import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// The Alt+Tab window switcher. Hyprland's ALT+TAB bind calls next() over
// IPC. The window maps at once, see-through and with nothing drawn, only to
// take the keyboard and hear Alt being released; the popup is drawn only if
// Alt is still held 150 ms later. So a quick tap goes straight back to the
// previous window without anything ever showing.
//
// Tab pressed again while Alt is held reaches the Hyprland bind (next()
// again), not this window. A very fast flick can let go of Alt before this
// window has the keyboard, so it never hears the release: the first key
// press that arrives without Alt held counts as the release (and is used up).
PanelWindow {
    id: root

    readonly property bool open: OverviewPanel.view === "alttab"
    // The popup is drawn (Alt held past the delay).
    property bool showing: false
    // The popup's items exist. Made when it first shows, kept through its
    // exit, dropped once the window is gone, so each opening takes fresh
    // pictures.
    property bool drawn: false
    onDrawnChanged: sync()
    onAddressesChanged: sync()
    onIndexChanged: reveal()

    // Scrolls the row to the picked one, once the items for it exist.
    function reveal() {
        Qt.callLater(() => {
            if (index < items.count)
                row.positionViewAtIndex(index, ListView.Contain);
        });
    }

    // The items, kept in a ListModel synced by hand: a JS array model would
    // rebuild every item (and retake every picture) whenever a window
    // closes.
    ListModel {
        id: items
    }

    function sync() {
        const next = drawn ? addresses : [];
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

    // Set on opening and kept until the window has gone, so the exit still
    // draws on the same screen after OverviewPanel forgets it.
    property string monitorName: ""
    // "all" (every window on this monitor) or "workspace"; starts from the
    // setting on every opening, backtick flips it for this opening only.
    property string scope: "all"
    // The windows offered, most recently used first, taken when it opens
    // (and again when the scope flips), and which one is picked.
    property var addresses: []
    property int index: 0

    readonly property int activeId: Hyprland.monitors.values.find(m => m.name === root.monitorName)?.activeWorkspace?.id ?? 0

    function windowOf(address: string): var {
        return Windows.list.find(w => w.address === address) ?? null;
    }

    function snapshot() {
        addresses = O.switcherList(Windows.order, Windows.list, monitorName, activeId, scope);
        index = O.firstPick(addresses);
    }

    // ── called over IPC ──

    function next() {
        if (open)
            index = O.cycle(index, addresses.length, 1);
        else
            start(1);
    }

    function back() {
        if (open)
            index = O.cycle(index, addresses.length, -1);
        else
            start(-1);
    }

    // Switches to the picked window and closes.
    function release() {
        if (!open)
            return;
        const address = addresses[index] ?? "";
        // In the order at once, so Alt+Tab pressed again straight away
        // already sees this switch.
        Windows.touch(address);
        closeThen(address !== "" ? () => Windows.focus(address) : null);
    }

    function cancel() {
        if (open)
            closeThen(null);
    }

    function flipScope() {
        scope = scope === "all" ? "workspace" : "all";
        snapshot();
    }

    // ── opening and closing ──

    function start(step: int) {
        // The focus view or the grid holds the screen: leave it be.
        if (OverviewPanel.view !== "")
            return;
        // A switch still waiting to be made happens now, so this opening
        // starts from it.
        if (released.running) {
            released.stop();
            root.runAfterClose();
        }
        // A popup still fading out from the last opening goes at once.
        drawn = false;
        monitorName = Hyprland.focusedMonitor?.name ?? "";
        scope = O.normalize({ altTabScope: Settings.altTabScope }).altTabScope;
        snapshot();
        if (addresses.length === 0)
            return;
        // Backwards from closed: start from the least recently used.
        if (step < 0)
            index = O.cycle(0, addresses.length, -1);
        OverviewPanel.toggle("alttab");
        keys.forceActiveFocus();
        delay.restart();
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

    // Closed from anywhere (another view opened, say): nothing more to draw.
    onOpenChanged: {
        if (!open) {
            delay.stop();
            showing = false;
        }
    }

    // A window that goes while it's open leaves the list; the pick stays on
    // the same window when it can.
    Connections {
        target: Windows

        function onListChanged() {
            if (!root.open)
                return;
            const picked = root.addresses[root.index];
            const next = O.prune(root.addresses, Windows.list.map(w => w.address));
            if (next.length === root.addresses.length)
                return;
            root.addresses = next;
            root.index = Math.max(0, Math.min(next.length - 1, next.indexOf(picked) >= 0 ? next.indexOf(picked) : root.index));
        }
    }

    // When this window lets go of the keyboard, Hyprland hands it back to
    // the window that had it, which would undo a switch asked for just
    // before. So the switch is asked for once the keyboard has been let go
    // (as in OverviewControl).
    property var afterClose: null

    function closeThen(action) {
        afterClose = action;
        delay.stop();
        showing = false;
        OverviewPanel.close();
        if (action)
            released.restart();
    }

    function runAfterClose() {
        const f = afterClose;
        afterClose = null;
        if (f)
            f();
    }

    Timer {
        id: released
        interval: 60
        onTriggered: root.runAfterClose()
    }

    // ── the window ──

    screen: Quickshell.screens.find(s => s.name === root.monitorName) ?? Quickshell.screens[0]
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
        duration: Math.ceil(160 / Math.max(0.5, Settings.motionSpeed))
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
    readonly property real rowW: Math.min(Math.max(1, addresses.length) * (itemW + itemGap) - itemGap, width * 0.9)

    Item {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            event.accepted = true;
            // Alt is up: the release was missed (a very fast flick).
            if (!(event.modifiers & Qt.AltModifier))
                root.release();
            else if (event.key === Qt.Key_Tab)
                root.next();
            else if (event.key === Qt.Key_Backtab)
                root.back();
            else if (event.key === Qt.Key_QuoteLeft)
                root.flipScope();
            else if (event.key === Qt.Key_Escape)
                root.cancel();
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt) {
                event.accepted = true;
                root.release();
            }
        }

        ModeSurface {
            anchors.centerIn: parent
            width: body.width
            height: body.height
            kind: "panel"
            shown: root.showing

            Rectangle {
                id: body
                width: root.rowW + 32
                height: root.itemH + 32
                radius: Theme.radius
                color: Theme.base
                border.width: 1
                border.color: Theme.overlay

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
                        selected: index === root.index
                        live: (window?.workspace ?? 0) === root.activeId
                        thumbW: root.thumbW
                        thumbH: root.thumbH
                        onClicked: {
                            root.index = index;
                            root.release();
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.addresses.length === 0
                    text: "No windows on this workspace"
                    color: Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
            }
        }
    }
}
