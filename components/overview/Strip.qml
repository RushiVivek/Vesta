import QtQuick
import qs.core

// The focus view's own layout (FocusView): the workspaces as a vertical
// strip of cards over the wallpaper, the selected one in the middle, the
// next ones peeking in above and below. A mode can draw its own instead
// (ModeDef.overviewView); this is the contract it keeps:
// in: control, drag, pictures, cards, wallpaper, slide, showing.
// out: axis, layoutKey, cardItem(id), tileItem(address), cardAt(pos),
// gapAt(pos), positions in window coordinates (the layout fills it).
Item {
    id: root

    property OverviewControl control
    property WindowDrag drag
    property WindowStills pictures
    property ListModel cards
    property string wallpaper: ""
    // Slides animate (off for the jump to the current card on opening).
    property bool slide: false
    property bool showing: false
    // (The in properties are set just after the layout is made, so bindings
    // outside the cards read them null-safe.)

    // Workspaces step up and down; the pick goes left and right.
    readonly property string axis: "vertical"
    // The strip slides under a still pointer.
    readonly property real layoutKey: strip.y

    // ── sizes (to tune with the user) ──

    readonly property real cardW: width * 0.56
    readonly property real cardH: height * 0.56
    readonly property real gap: height * 0.06
    readonly property real pitch: cardH + gap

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

    Backdrop {
        anchors.fill: parent
        source: root.wallpaper
    }

    Item {
        id: strip
        x: (root.width - root.cardW) / 2
        y: root.height / 2 - root.cardH / 2 - (root.control?.index ?? 0) * root.pitch
        width: root.cardW
        height: (root.cards?.count ?? 0) * root.pitch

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
            readonly property int gap: (root.drag?.insertId ?? 0) > 0 ? root.gapIndex(root.drag.pointer) : -1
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
            model: root.cards

            WorkspaceCard {
                required property int index
                required property int wid
                y: index * root.pitch
                width: root.cardW
                height: root.cardH
                workspace: wid
                monitor: root.control.monitorName
                monitorWidth: root.width
                monitorHeight: root.height
                selected: wid === root.control.selectedId
                dropTarget: wid === root.drag.dropId
                live: wid === root.control.activeId
                // Hidden windows keep drawing while a view is open
                // (LiveHidden); their pictures are taken this often.
                poll: 100
                wallpaper: root.wallpaper
                hiddenAddress: root.drag.pendingAddress
                pickedAddress: wid === root.control.selectedId ? root.control.pickedAddress : ""
                stills: root.pictures.urls
                onClicked: root.control.go(wid)
                onTileClicked: address => root.control.openWindow(address, wid)
                onTileDragStarted: (tile, pos) => {
                    // Taken before the drag hides the tile.
                    root.pictures.grab(tile, tile.window.address, null);
                    root.drag.start(wid, tile, pos);
                }
                onTileDragMoved: pos => root.drag.move(pos)
                onTileDragEnded: (address, pos) => root.drag.end(address, pos)
            }
        }
    }
}
