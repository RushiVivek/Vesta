import QtQuick
import qs.services

// A window being dragged from one card to another: its ghost under the
// pointer, and the move when it's dropped on another workspace. The view
// says which workspace is under a point (`cardAt`); anything else (a drop
// on nothing, on its own card, a window that closed meanwhile) does nothing.
// Fill the view with it, above the cards.
Item {
    id: root

    // (point in window coordinates) => workspace id, 0 for none.
    property var cardAt: pos => 0
    // (point) => the id a new workspace would get if dropped there (the
    // gap between two cards in the focus view), 0 for none.
    property var gapAt: pos => 0
    // Bumped by the view when the cards move under a still pointer, so the
    // drop target is read again.
    property real layoutKey: 0

    property Item tile: null
    property string address: ""
    // The workspace it was picked up from.
    property int from: 0
    // The pointer, in window coordinates.
    property point pointer
    readonly property bool dragging: tile !== null
    readonly property int dropId: {
        layoutKey;
        const id = dragging ? cardAt(pointer) : 0;
        return id === from ? 0 : id;
    }
    // Dropping here inserts a new workspace with this id (0: it doesn't).
    readonly property int insertId: {
        layoutKey;
        return dragging && dropId === 0 ? gapAt(pointer) : 0;
    }

    // Dropped on a gap: the view inserts the workspace (OverviewControl).
    signal insertRequested(string address, int k)

    // Dropped and asked to move: kept out of sight until Hyprland's list
    // shows it moved, so it doesn't flash back on its old card.
    property string pendingAddress: ""
    property int pendingTo: 0

    function start(workspace: int, t: Item, pos: point) {
        address = t.window.address;
        from = workspace;
        pointer = pos;
        tile = t;
    }

    function move(pos: point) {
        pointer = pos;
    }

    function end(addr: string, pos: point) {
        if (!dragging)
            return;
        pointer = pos;
        const to = dropId;
        const k = insertId;
        tile = null;
        if ((to > 0 || k > 0) && Windows.list.some(w => w.address === addr)) {
            pendingAddress = addr;
            pendingTo = to > 0 ? to : k;
            pendingTimer.restart();
            if (to > 0)
                Windows.moveTo(addr, to);
            else
                root.insertRequested(addr, k);
        }
    }

    function cancel() {
        tile = null;
    }

    Connections {
        target: Windows

        function onListChanged() {
            // The dragged window closed: the drag ends with it.
            if (root.dragging && !Windows.list.some(w => w.address === root.address))
                root.tile = null;
            if (root.pendingAddress !== "" && Windows.list.some(w => w.address === root.pendingAddress && w.workspace === root.pendingTo))
                root.pendingAddress = "";
        }
    }

    // A move Hyprland refused never shows up: give the window back.
    Timer {
        id: pendingTimer
        interval: 1000
        onTriggered: root.pendingAddress = ""
    }

    // The ghost, held where it was grabbed; its own tile is hidden meanwhile.
    ShaderEffectSource {
        visible: root.dragging
        sourceItem: root.tile
        hideSource: root.dragging
        width: root.tile?.width ?? 0
        height: root.tile?.height ?? 0
        x: root.pointer.x - width * (root.tile?.grab.x ?? 0.5)
        y: root.pointer.y - height * (root.tile?.grab.y ?? 0.5)
        opacity: 0.85
    }
}
