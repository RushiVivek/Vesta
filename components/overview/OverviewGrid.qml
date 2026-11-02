import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// The grid view (hyprexpo-style): this monitor's workspaces as a grid of
// cards, each the monitor's shape, centred. Auto fits the grid to the
// workspaces in use; Fixed shows 1..cols*rows including the empty ones. It
// holds the keyboard while open. Like FocusView this is the window, the grid
// and the wiring; the keys and Hyprland commands are OverviewControl, a drag
// is WindowDrag, and a card's look is WorkspaceCard.
PanelWindow {
    id: root

    readonly property bool open: OverviewPanel.view === "grid"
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

    readonly property var cfg: O.normalize({
        gridMode: Settings.overviewGridMode,
        gridCols: Settings.overviewGridCols,
        gridRows: Settings.overviewGridRows
    })
    readonly property bool fixed: cfg.gridMode === "fixed"
    readonly property int count: control.ids.length
    readonly property var shape: fixed ? { cols: cfg.gridCols, rows: cfg.gridRows } : O.gridShape(count)
    readonly property int cols: shape.cols
    // Auto's shape already has rows for every card (gridShape grows downwards),
    // and Fixed never lists more than cols x rows, so the shape's rows are enough.
    readonly property int rows: shape.rows

    // The selection, the keys and the Hyprland commands.
    OverviewControl {
        id: control
        // monitorName is set on opening and kept until the view has gone,
        // so the exit still has its cards after OverviewPanel forgets it.
        hoverSelects: true
        beforeMove: (address, done) => pictures.grab(root.tileItem(address), address, done)
        stepper: (i, dir) => O.gridStep(i, control.ids.length, root.cols, dir)
    }

    // The list follows the workspaces only while the view is showing. Once it
    // starts closing it is frozen, so the exit zooms into the layout the user
    // saw: going to another workspace 60 ms in would otherwise drop a card or
    // change the shape under the zoom. Opening again re-reads it.
    Binding {
        target: control
        property: "ids"
        when: root.showing || root.open
        restoreMode: Binding.RestoreNone
        value: root.fixed ? O.fixedList(Windows.workspaces(), control.monitorName, root.cfg.gridCols, root.cfg.gridRows) : O.autoList(Windows.workspaces(), control.monitorName, control.activeId)
    }

    // Bumped per opening, so the wallpaper is read again (it may have
    // changed while closed; the image cache would keep the old one).
    property int openCount: 0
    readonly property string wallpaper: linger.active ? "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper?" + openCount : ""

    // ── sizes (to tune with the user) ──

    readonly property real gap: Math.min(width, height) * 0.02
    // Cards keep the monitor's shape and fill 90 % of the screen at most.
    readonly property real cardW: Math.max(1, Math.min((width * 0.9 - gap * (cols - 1)) / cols, (height * 0.9 - gap * (rows - 1)) / rows * width / Math.max(1, height)))
    readonly property real cardH: cardW * height / Math.max(1, width)
    readonly property real gridW: cols * cardW + (cols - 1) * gap
    readonly property real gridH: rows * cardH + (rows - 1) * gap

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
        const p = grid.mapFromItem(null, pos.x, pos.y);
        const col = Math.floor(p.x / (cardW + gap));
        const row = Math.floor(p.y / (cardH + gap));
        if (p.x < 0 || p.y < 0 || col >= cols || row >= rows || p.x - col * (cardW + gap) > cardW || p.y - row * (cardH + gap) > cardH)
            return 0;
        const i = row * cols + col;
        return i < cards.count ? cards.get(i).wid : 0;
    }

    // ── opening and closing ──

    Connections {
        target: OverviewPanel

        function onViewChanged(): void {
            if (root.open && !root.showing) {
                // Re-opened mid-close on the same monitor: carry on from
                // where it is. Anything else starts afresh.
                const fresh = !linger.active || OverviewPanel.monitor !== control.monitorName;
                if (fresh) {
                    control.monitorName = OverviewPanel.monitor;
                    root.openCount++;
                }
                Windows.refresh();
                // The Binding reads the list as soon as the view opens; then
                // the cards, the start pose, and only then the zoom.
                root.sync();
                control.begin();
                root.show();
                keys.forceActiveFocus();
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
                id: grid
                x: (root.width - root.gridW) / 2
                y: (root.height - root.gridH) / 2
                width: root.gridW
                height: root.gridH

                Repeater {
                    id: cardRepeater
                    model: cards

                    WorkspaceCard {
                        required property int index
                        required property int wid
                        x: (index % root.cols) * (root.cardW + root.gap)
                        y: Math.floor(index / root.cols) * (root.cardH + root.gap)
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
                layoutKey: grid.x + grid.y + root.cols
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
