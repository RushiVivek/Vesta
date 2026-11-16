import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// The focus view (niri-style): this monitor's workspaces, an empty one
// always last, by default as a vertical strip of cards (Strip) or as the
// mode draws them (ModeDef.overviewView). It holds the keyboard while open.
// This file is the window and the wiring; the layout places and draws the
// cards. What the keys and clicks mean lives in OverviewControl, a drag in
// WindowDrag; how a card looks in WorkspaceCard and WindowTile; how it
// opens and closes is the mode's `overview` choreography.
PanelWindow {
    id: root

    readonly property bool open: OverviewPanel.view === "focus"
    // Turned on only once the cards for this opening exist, so the zoom
    // finds the card it starts from.
    property bool showing: false
    // The first opening maps the window before it has a size, and the zoom
    // reads its start pose (the card's size) the moment it starts showing,
    // so it waits for the real size first. Keys already work meanwhile.
    property bool waitingForSize: false

    function show() {
        if (width > 0)
            showing = true;
        else
            waitingForSize = true;
    }

    onWidthChanged: {
        if (waitingForSize && width > 0) {
            waitingForSize = false;
            if (open)
                showing = true;
        }
    }

    // ── what's shown ──

    // The selection, the keys and the Hyprland commands.
    OverviewControl {
        id: control
        // monitorName is set on opening and kept until the view has gone,
        // so the exit still has its cards after OverviewPanel forgets it.
        // Workspaces step along the layout's axis; on the strip the pick
        // goes across it, on a sideways layout the cross arrows do nothing.
        pickDirs: root.vertical ? ["left", "right"] : []
        insertDirs: [root.prevDir, root.nextDir]
        beforeMove: (address, done) => pictures.grab(root.tileItem(address), address, done)
        stepper: (i, dir) => dir === root.prevDir ? O.stripStep(i, control.ids.length, -1) : dir === root.nextDir ? O.stripStep(i, control.ids.length, 1) : i
    }

    // The layout's axis, and its two directions.
    readonly property bool vertical: (layout.item?.axis ?? "vertical") === "vertical"
    readonly property string prevDir: vertical ? "up" : "left"
    readonly property string nextDir: vertical ? "down" : "right"

    // The list is read when the view opens and then held until it has gone:
    // an empty workspace Hyprland removes 60 ms into the exit would
    // otherwise slide a card while the zoom heads for its start pose.
    Binding {
        target: control
        property: "ids"
        when: root.showing || root.open
        restoreMode: Binding.RestoreNone
        value: O.focusList(Windows.workspaces(), control.monitorName)
    }

    // Bumped per opening, so the wallpaper is read again (it may have
    // changed while closed; the image cache would keep the old one).
    property int openCount: 0
    readonly property string wallpaper: linger.active ? "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper?" + openCount : ""

    // The cards, kept in a ListModel synced by hand: a JS array model would
    // rebuild every card (and restart every picture) on each change.
    ListModel {
        id: cards
    }

    function sync() {
        const next = control.ids;
        for (let i = cards.count - 1; i >= 0; i--)
            if (next.indexOf(cards.get(i).wid) < 0)
                cards.remove(i);
        for (let i = 0; i < next.length; i++)
            if (i >= cards.count || cards.get(i).wid !== next[i])
                cards.insert(i, { wid: next[i] });
    }
    Connections {
        target: control

        function onIdsChanged() {
            if (linger.active)
                root.sync();
        }
    }

    function cardItem(id: int): Item {
        return layout.item?.cardItem(id) ?? null;
    }

    function tileItem(address: string): Item {
        return layout.item?.tileItem(address) ?? null;
    }

    function cardAt(pos: point): int {
        return layout.item?.cardAt(pos) ?? 0;
    }

    // The pointer moved (window coordinates): the window under it is picked.
    function hoverAt(pos: point) {
        if (!control.pointerMoved(pos))
            return;
        const id = cardAt(pos);
        const card = id > 0 ? cardItem(id) : null;
        if (card)
            control.hover(card.windowAt(card.mapFromItem(null, pos.x, pos.y)), id);
    }

    // Moved windows keep their picture in their new card.
    WindowStills {
        id: pictures
    }

    // ── dragging a window ──

    // Held near either end of the layout's axis, the layout slides along.
    Timer {
        readonly property real at: root.vertical ? drag.pointer.y : drag.pointer.x
        readonly property real end: root.vertical ? root.height : root.width
        interval: 450
        repeat: true
        running: drag.dragging && (at < 60 || at > end - 60)
        onTriggered: control.step(at < 60 ? root.prevDir : root.nextDir)
    }

    // ── opening and closing ──

    // No slide for the jump to the current card on opening.
    property bool slide: false

    Connections {
        target: OverviewPanel

        function onViewChanged(): void {
            if (root.open && !root.showing) {
                // Re-opened mid-close on the same monitor: carry on from
                // where it is. Anything else starts afresh.
                const fresh = !linger.active || OverviewPanel.monitor !== control.monitorName;
                root.slide = !fresh;
                if (fresh) {
                    control.monitorName = OverviewPanel.monitor;
                    root.openCount++;
                }
                Windows.refresh();
                root.sync();
                control.begin();
                root.slide = true;
                keys.forceActiveFocus();
                root.show();
            } else if (!root.open) {
                root.waitingForSize = false;
            }
            if (!root.open && root.showing) {
                drag.cancel();
                root.showing = false;
            }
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
    WlrLayershell.namespace: "vesta-overview"
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // Closing, the pointer passes through to the desktop while the exit
    // plays, so the next click isn't swallowed.
    mask: root.showing ? full : noInput
    FullRegion {
        id: full
        target: root.contentItem
    }
    Region {
        id: noInput
    }

    Linger {
        id: linger
        when: root.showing || root.waitingForSize
        // Outlasts the zoom out (240 ms at speed 1).
        duration: Math.ceil(280 / Math.max(0.5, Math.min(2, Settings.motionSpeed)))
        // Gone: the cards (and their pictures) go too.
        onActiveChanged: {
            if (!active) {
                cards.clear();
                pictures.clear();
            }
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => control.key(event)

        ModeSurface {
            anchors.fill: parent
            kind: "overview"
            shown: root.showing
            anchorItem: root.cardItem(control.landingId)

            Loader {
                id: layout
                anchors.fill: parent
                sourceComponent: Mode.resolved("overviewView") ?? stripComponent
                onLoaded: {
                    item.control = control;
                    item.drag = drag;
                    item.pictures = pictures;
                    item.cards = cards;
                    item.wallpaper = Qt.binding(() => root.wallpaper);
                    item.slide = Qt.binding(() => root.slide);
                    item.showing = Qt.binding(() => root.showing);
                }
            }
            Component {
                id: stripComponent

                Strip {}
            }

            WindowDrag {
                id: drag
                anchors.fill: parent
                z: 10
                cardAt: pos => root.cardAt(pos)
                gapAt: pos => layout.item?.gapAt(pos) ?? 0
                // The layout slides under a still pointer.
                layoutKey: layout.item?.layoutKey ?? 0
                onInsertRequested: (address, k) => control.insertAt(k, address, true)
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
                    const d = wheel > 0 ? root.prevDir : root.nextDir;
                    wheel = 0;
                    if (now - last < 120)
                        return;
                    last = now;
                    control.step(d);
                }
            }
        }

        // The pointer, watched here outside the zoom: in window coordinates,
        // a pointer resting while the cards move or zoom under it stays put,
        // so it picks nothing. It takes no clicks or drags.
        MouseArea {
            anchors.fill: parent
            z: 30
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
            onPositionChanged: event => root.hoverAt(Qt.point(event.x, event.y))
        }
    }
}
