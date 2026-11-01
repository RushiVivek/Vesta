import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// The focus view (niri-style): this monitor's workspaces as a vertical strip
// of cards, the selected one in the middle, the next ones peeking in above
// and below, an empty one always last. It holds the keyboard while open.
// What the keys and clicks mean lives here, a drag in WindowDrag; how a card
// looks lives in WorkspaceCard and WindowTile; how it opens and closes is
// the mode's `overview` choreography.
PanelWindow {
    id: root

    readonly property bool open: OverviewPanel.view === "focus"
    // Turned on only once the cards for this opening exist, so the zoom
    // finds the card it starts from.
    property bool showing: false

    // ── what's shown ──

    // Kept from opening until the view has gone, so the exit animation
    // still has its cards after OverviewPanel forgets the monitor.
    property string monitorName: ""
    readonly property var ids: O.focusList(Windows.workspaces(), monitorName)
    readonly property int activeId: Hyprland.monitors.values.find(m => m.name === root.monitorName)?.activeWorkspace?.id ?? 0
    // The workspace that was showing when it opened (Esc goes back to it).
    property int startId: 0
    property int selectedId: 0
    // The card the exit zooms into: where you're going, else where you were.
    property int landingId: 0
    // Bumped per opening, so the wallpaper is read again (it may have
    // changed while closed; the image cache would keep the old one).
    property int openCount: 0
    readonly property string wallpaper: linger.active ? "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper?" + openCount : ""

    // The selected card's place; a workspace that has gone (emptied and
    // removed) leaves the selection on the next one.
    readonly property int index: {
        const i = ids.findIndex(id => id >= selectedId);
        return i < 0 ? ids.length - 1 : i;
    }

    // ── sizes (to tune with the user) ──

    readonly property real cardW: width * 0.56
    readonly property real cardH: height * 0.56
    readonly property real gap: height * 0.06
    readonly property real pitch: cardH + gap

    // The cards, kept in a ListModel synced by hand: a JS array model would
    // rebuild every card (and restart every picture) on each change.
    ListModel {
        id: cards
    }

    function sync() {
        const next = ids;
        for (let i = cards.count - 1; i >= 0; i--)
            if (next.indexOf(cards.get(i).wid) < 0)
                cards.remove(i);
        for (let i = 0; i < next.length; i++)
            if (i >= cards.count || cards.get(i).wid !== next[i])
                cards.insert(i, { wid: next[i] });
    }
    onIdsChanged: {
        if (linger.active)
            sync();
    }

    function cardItem(id: int): Item {
        cardRepeater.count;
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (c && c.workspace === id)
                return c;
        }
        return null;
    }

    // The workspace of the card under a point (window coordinates), 0 for
    // none (the gaps count as none).
    function cardAt(pos: point): int {
        const p = strip.mapFromItem(null, pos.x, pos.y);
        if (p.x < 0 || p.x > cardW || p.y < 0)
            return 0;
        const i = Math.floor(p.y / pitch);
        if (i >= cards.count || p.y - i * pitch > cardH)
            return 0;
        return cards.get(i).wid;
    }

    // ── what the keys and clicks do ──

    function step(d: int) {
        if (ids.length > 0)
            selectedId = ids[O.stripStep(index, ids.length, d)];
    }

    function go(id: int) {
        landingId = id;
        closeThen(id !== activeId ? () => Windows.goTo(id) : null);
    }

    function openWindow(address: string, id: int) {
        landingId = id;
        closeThen(() => Windows.focus(address));
    }

    // When the overview lets go of the keyboard, Hyprland hands it back to
    // the window that had it and follows that window to its workspace,
    // undoing a switch asked for just before. So the switch is asked for
    // once the keyboard has been let go.
    property var afterClose: null

    function closeThen(action) {
        afterClose = action;
        OverviewPanel.close();
        if (action)
            released.restart();
    }

    Timer {
        id: released
        interval: 60
        onTriggered: {
            const f = root.afterClose;
            root.afterClose = null;
            if (f)
                f();
        }
    }

    function cancel() {
        landingId = startId;
        OverviewPanel.close();
    }

    // Shift+↑/↓: the selected workspace's most recently used window goes to
    // the workspace above/below. The selection stays.
    function moveRecent(d: int) {
        const to = index + d;
        if (to < 0 || to >= ids.length || ids[index] !== selectedId)
            return;
        const here = Windows.list.filter(w => w.workspace === selectedId && w.monitor === monitorName);
        if (here.length === 0)
            return;
        const recent = Windows.order.find(a => here.some(w => w.address === a)) ?? here[0].address;
        Windows.moveTo(recent, ids[to]);
    }

    function key(event) {
        const shift = event.modifiers & Qt.ShiftModifier;
        switch (event.key) {
        case Qt.Key_Up:
        case Qt.Key_K:
            shift ? moveRecent(-1) : step(-1);
            break;
        case Qt.Key_Down:
        case Qt.Key_J:
            shift ? moveRecent(1) : step(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            go(selectedId);
            break;
        case Qt.Key_Escape:
            cancel();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    // ── dragging a window ──

    // Held near the top or bottom edge, the strip slides along.
    Timer {
        interval: 450
        repeat: true
        running: drag.dragging && (drag.pointer.y < 60 || drag.pointer.y > root.height - 60)
        onTriggered: root.step(drag.pointer.y < 60 ? -1 : 1)
    }

    // ── opening and closing ──

    // No slide for the jump to the current card on opening.
    property bool slide: false

    Connections {
        target: OverviewPanel

        function onViewChanged(): void {
            if (root.open && !root.showing) {
                // Re-opened mid-close: carry on from where it is.
                const fresh = !linger.active;
                root.slide = !fresh;
                if (fresh) {
                    root.monitorName = OverviewPanel.monitor;
                    root.openCount++;
                }
                Windows.refresh();
                root.startId = root.activeId > 0 ? root.activeId : (root.ids[0] ?? 0);
                root.selectedId = root.startId;
                root.landingId = root.startId;
                root.sync();
                root.slide = true;
                keys.forceActiveFocus();
                root.showing = true;
            } else if (!root.open && root.showing) {
                drag.cancel();
                root.showing = false;
            }
        }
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
    WlrLayershell.namespace: "vesta-overview"
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // Closing, the pointer passes through to the desktop while the exit
    // plays, so the next click isn't swallowed.
    mask: root.showing ? null : noInput
    Region {
        id: noInput
    }

    Linger {
        id: linger
        when: root.showing
        // Outlasts the zoom out (240 ms at speed 1).
        duration: Math.ceil(280 / Math.max(0.5, Settings.motionSpeed))
        // Gone: the cards (and their pictures) go too.
        onActiveChanged: {
            if (!active)
                cards.clear();
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => root.key(event)

        ModeSurface {
            anchors.fill: parent
            kind: "overview"
            shown: root.showing
            anchorItem: root.cardItem(root.landingId)

            Backdrop {
                anchors.fill: parent
                source: root.wallpaper
            }

            Item {
                id: strip
                x: (root.width - root.cardW) / 2
                y: root.height / 2 - root.cardH / 2 - root.index * root.pitch
                width: root.cardW
                height: cards.count * root.pitch

                Behavior on y {
                    enabled: root.slide && !Settings.reduceMotion
                    NumberAnimation {
                        duration: 300 / Math.max(0.5, Math.min(2, Settings.motionSpeed))
                        easing.type: Easing.OutCubic
                    }
                }

                Repeater {
                    id: cardRepeater
                    model: cards

                    WorkspaceCard {
                        required property int index
                        required property int wid
                        y: index * root.pitch
                        width: root.cardW
                        height: root.cardH
                        workspace: wid
                        monitor: root.monitorName
                        monitorWidth: root.width
                        monitorHeight: root.height
                        selected: wid === root.selectedId
                        dropTarget: wid === drag.dropId
                        live: wid === root.activeId
                        wallpaper: root.wallpaper
                        hiddenAddress: drag.pendingAddress
                        onClicked: root.go(wid)
                        onTileClicked: address => root.openWindow(address, wid)
                        onTileDragStarted: (tile, pos) => drag.start(wid, tile, pos)
                        onTileDragMoved: pos => drag.move(pos)
                        onTileDragEnded: (address, pos) => drag.end(address, pos)
                    }
                }
            }

            WindowDrag {
                id: drag
                anchors.fill: parent
                z: 10
                cardAt: pos => root.cardAt(pos)
                // The strip slides under a still pointer.
                layoutKey: strip.y
            }

            // The wheel, over everything; it takes no clicks.
            MouseArea {
                anchors.fill: parent
                z: 20
                acceptedButtons: Qt.NoButton
                property real wheel: 0
                property double last: 0
                // One step per notch, and at most one per 120 ms, so a
                // touchpad's stream of small steps doesn't race away.
                onWheel: event => {
                    wheel += event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x;
                    if (Math.abs(wheel) < 120)
                        return;
                    const now = Date.now();
                    const d = wheel > 0 ? -1 : 1;
                    wheel = 0;
                    if (now - last < 120)
                        return;
                    last = now;
                    root.step(d);
                }
            }
        }
    }
}
