import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// The focus view (niri-style): this monitor's workspaces as a vertical strip
// of cards, the selected one in the middle, the next ones peeking in above
// and below, an empty one always last. It holds the keyboard while open.
// This file is the window, the strip and the wiring. What the keys and clicks
// mean lives in OverviewControl, a drag in WindowDrag; how a card looks in
// WorkspaceCard and WindowTile; how it opens and closes is the mode's
// `overview` choreography.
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
        pickDirs: ["left", "right"]
        inserts: true
        beforeMove: (address, done) => pictures.grab(root.tileItem(address), address, done)
        stepper: (i, dir) => dir === "up" ? O.stripStep(i, control.ids.length, -1) : dir === "down" ? O.stripStep(i, control.ids.length, 1) : i
    }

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
        cardRepeater.count;
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (c && c.workspace === id)
                return c;
        }
        return null;
    }

    // The tile drawing a window, on whichever card has it.
    function tileItem(address: string): Item {
        for (let i = 0; i < cardRepeater.count; i++) {
            const t = cardRepeater.itemAt(i)?.tileFor(address) ?? null;
            if (t)
                return t;
        }
        return null;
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

    // The gap a point is in (window coordinates): i for the one under
    // card i, -1 for none. Only gaps between two cards count.
    function gapIndex(pos: point): int {
        const p = strip.mapFromItem(null, pos.x, pos.y);
        if (p.x < 0 || p.x > cardW || p.y < 0)
            return -1;
        const i = Math.floor(p.y / pitch);
        return i < cards.count - 1 && p.y - i * pitch > cardH ? i : -1;
    }

    // Dropping in the gap below card i makes a new workspace right after it.
    function gapAt(pos: point): int {
        const i = gapIndex(pos);
        return i >= 0 ? cards.get(i).wid + 1 : 0;
    }

    // ── dragging a window ──

    // Held near the top or bottom edge, the strip slides along.
    Timer {
        interval: 450
        repeat: true
        running: drag.dragging && (drag.pointer.y < 60 || drag.pointer.y > root.height - 60)
        onTriggered: control.step(drag.pointer.y < 60 ? "up" : "down")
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

            Backdrop {
                anchors.fill: parent
                source: root.wallpaper
            }

            Item {
                id: strip
                x: (root.width - root.cardW) / 2
                y: root.height / 2 - root.cardH / 2 - control.index * root.pitch
                width: root.cardW
                height: cards.count * root.pitch

                Behavior on y {
                    enabled: root.slide && !Settings.reduceMotion
                    NumberAnimation {
                        duration: 300 / Math.max(0.5, Math.min(2, Settings.motionSpeed))
                        easing.type: Easing.OutCubic
                    }
                }

                // Where a dragged window would make a new workspace: a bar
                // across the gap it's over.
                Rectangle {
                    readonly property int gap: drag.insertId > 0 ? root.gapIndex(drag.pointer) : -1
                    visible: gap >= 0
                    x: -root.cardW * 0.04
                    width: root.cardW * 1.08
                    height: Math.max(4, root.gap * 0.18)
                    y: gap * root.pitch + root.cardH + (root.gap - height) / 2
                    radius: Theme.corner(height / 2)
                    color: Theme.accent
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
                        monitor: control.monitorName
                        monitorWidth: root.width
                        monitorHeight: root.height
                        selected: wid === control.selectedId
                        dropTarget: wid === drag.dropId
                        live: wid === control.activeId
                        // Hidden windows keep drawing while a view is open
                        // (LiveHidden); their pictures are taken this often.
                        poll: 100
                        wallpaper: root.wallpaper
                        hiddenAddress: drag.pendingAddress
                        pickedAddress: wid === control.selectedId ? control.pickedAddress : ""
                        stills: pictures.urls
                        onClicked: control.go(wid)
                        onTileClicked: address => control.openWindow(address, wid)
                        onTileDragStarted: (tile, pos) => {
                            // Taken before the drag hides the tile.
                            pictures.grab(tile, tile.window.address, null);
                            drag.start(wid, tile, pos);
                        }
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
                gapAt: pos => root.gapAt(pos)
                // The strip slides under a still pointer.
                layoutKey: strip.y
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
                    const d = wheel > 0 ? "up" : "down";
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
