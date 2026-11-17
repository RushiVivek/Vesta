import QtQuick
import Quickshell.Hyprland
import qs.services
import "../../services/lib/overview.js" as O

// What an overview view does, apart from how it's drawn: which workspace is
// selected (by id, so it survives the list changing), which of its windows
// is picked (by address, the same way), what the keys mean, and the
// Hyprland commands for going, focusing and moving. The focus view and the
// grid share it; each gives its own list (`ids`) and its own stepping
// (`stepper`), so a mode could redraw a view without touching this.
QtObject {
    id: root

    // The monitor the view is on (its name), and the workspaces it shows in
    // order. Set by the view.
    property string monitorName: ""
    property var ids: []
    // (index, direction) => index: how "up", "down", "left" and "right"
    // move through `ids`. A direction that goes nowhere returns `index`;
    // one that isn't a step at all (across a strip) returns -1.
    property var stepper: (i, dir) => i
    // Directions that step the pick instead of the selection (the focus
    // view's left and right, which have no workspace to go to).
    property var pickDirs: []
    // Whether hovering a window on another card selects that card too. The
    // grid does; in the focus view it would slide the strip under the pointer.
    property bool hoverSelects: false
    // (address, done): called before a window is moved, so the view can
    // keep its picture (WindowStills); `done` does the move.
    property var beforeMove: (address, done) => done()

    readonly property int activeId: Hyprland.monitors.values.find(m => m.name === root.monitorName)?.activeWorkspace?.id ?? 0
    // The workspace that was showing when it opened (Esc goes back to it).
    property int startId: 0
    property int selectedId: 0
    // The card the exit zooms into: where you're going, else where you were.
    property int landingId: 0
    // A selected id not in the list yet (a workspace just inserted, before
    // Hyprland lists it) counts as being where it will appear.
    readonly property int index: {
        const i = ids.indexOf(selectedId);
        return i >= 0 ? i : Math.max(0, Math.min(ids.length - 1, ids.filter(id => id < selectedId).length));
    }
    // The arrows that, with Alt, insert a workspace: the focus view's
    // ["up", "down"] (["left", "right"] on a sideways layout). [] = none.
    property var insertDirs: []

    // Where an id that has gone (its workspace emptied and removed) moves
    // to: the next one along, else the last.
    function nearest(id: int): int {
        const next = ids.find(i => i >= id);
        return next ?? (ids.length > 0 ? ids[ids.length - 1] : 0);
    }

    onIdsChanged: {
        if (ids.length === 0)
            return;
        // A window on its way to a new workspace keeps the selection there.
        if (ids.indexOf(selectedId) < 0 && following === "")
            select(nearest(selectedId));
        if (landingId !== 0 && ids.indexOf(landingId) < 0)
            landingId = nearest(landingId);
    }

    // A new opening: on the workspace showing, nothing left over from the
    // last one.
    function begin() {
        // A click's switch still waiting happens now, so this opening
        // starts from it (as AltTabControl does).
        if (released.running) {
            released.stop();
            runAfterClose();
        }
        afterClose = null;
        startId = activeId > 0 && ids.indexOf(activeId) >= 0 ? activeId : (ids[0] ?? 0);
        startWindow = Windows.active;
        following = "";
        hoverFrom = null;
        select(startId);
        landingId = startId;
    }

    // A workspace newly selected starts with its most recently used window
    // picked.
    function select(id: int) {
        selectedId = id;
        pickedAddress = recentWindow(id);
    }

    function step(dir: string) {
        const to = ids.length > 0 ? stepper(index, dir) : -1;
        if (to >= 0)
            select(ids[to]);
    }

    // ── the picked window ──

    property string pickedAddress: ""
    // The selected workspace's windows in the order they're seen, so
    // stepping the pick goes the way the eye does.
    readonly property var here: O.byPosition(Windows.list.filter(w => w.workspace === selectedId && w.monitor === monitorName), Windows.order)
    // `here` as it was, to find a gone window's neighbour.
    property var hereBefore: []
    // A window just moved, which the selection followed: picked though the
    // list doesn't show it in its new place yet.
    property string following: ""

    onHereChanged: {
        if (following !== "" && here.indexOf(following) >= 0)
            following = "";
        if (following === "" || pickedAddress !== following)
            pickedAddress = O.keepPick(hereBefore, pickedAddress, here);
        hereBefore = here;
    }

    function stepPick(step: int, wrap: bool) {
        pickedAddress = O.stepPick(here, pickedAddress, step, wrap);
        following = "";
    }

    // Where the pointer was last seen (window coordinates), null until it
    // is. The view also reports a pointer that's still when the cards move
    // under it; only a real move picks.
    property var hoverFrom: null

    // Whether the pointer really moved since it was last seen.
    function pointerMoved(pos: point): bool {
        const moved = hoverFrom !== null && (pos.x !== hoverFrom.x || pos.y !== hoverFrom.y);
        hoverFrom = pos;
        return moved;
    }

    // The pointer moved onto a window (address) of a card (id): it's picked.
    function hover(address: string, id: int) {
        if (address === "" || (id !== selectedId && !hoverSelects))
            return;
        selectedId = id;
        pickedAddress = address;
        following = "";
    }

    function go(id: int) {
        landingId = id;
        closeThen(id !== activeId ? () => Windows.goTo(id) : null);
    }

    function openWindow(address: string, id: int) {
        landingId = id;
        closeThen(() => Windows.focus(address));
    }

    // The window focused when it opened. On close Hyprland gives the
    // keyboard back to it and follows it to its workspace: if it was moved
    // meanwhile, Esc goes back to the workspace you were on instead.
    property string startWindow: ""

    function cancel() {
        landingId = startId;
        const w = Windows.list.find(w => w.address === startWindow);
        closeThen(w && w.workspace !== startId ? () => Windows.goTo(root.startId) : null);
    }

    // The most recently used window of a workspace on this monitor, "" if
    // it has none.
    function recentWindow(id: int): string {
        const here = Windows.list.filter(w => w.workspace === id && w.monitor === monitorName);
        if (here.length === 0)
            return "";
        return Windows.order.find(a => here.some(w => w.address === a)) ?? here[0].address;
    }

    // Shift+direction: the picked window goes to the neighbour that way,
    // and the selection follows it there, still picked. The neighbour may be
    // the empty one at the end: it becomes a real workspace with the same
    // id, so the selection lands on it.
    function movePicked(dir: string) {
        const to = stepper(index, dir);
        const address = pickedAddress;
        if (to === index || to < 0 || address === "")
            return;
        const id = ids[to];
        beforeMove(address, () => Windows.moveTo(address, id));
        following = address;
        followTimer.restart();
        selectedId = id;
        pickedAddress = address;
    }

    // Alt+↑ / Alt+↓ (insertDirs), or a drop between two cards: a new workspace at id
    // `k` (just before or just after the selected one) with the picked
    // window in it; the ones from `k` up are renumbered (O.insertPlan).
    // Refused when that would renumber another monitor's workspace.
    function insertPicked(dir: string) {
        if (insertDirs.indexOf(dir) >= 0)
            insertAt(O.insertTarget(dir, selectedId), pickedAddress, false);
    }

    // `dragged`: its picture was already kept when the drag started.
    function insertAt(k: int, address: string, dragged: bool) {
        if (address === "")
            return;
        const plan = O.insertPlan(Windows.workspaces(), monitorName, k, activeId);
        if (!plan.ok) {
            console.log("overview: no workspace inserted at " + k + ": " + plan.reason);
            return;
        }
        // Esc goes back to the workspace that was showing, under its new
        // number if it got one (if this window was all it held, it's k now).
        const renumbered = id => !plan.moves.some(m => m.from === id) ? id : Windows.list.some(w => w.workspace === id && w.address !== address) ? id + 1 : k;
        startId = renumbered(startId);
        landingId = renumbered(landingId);
        if (dragged)
            Windows.insert(plan, address);
        else
            beforeMove(address, () => Windows.insert(plan, address));
        following = address;
        followTimer.restart();
        selectedId = k;
        pickedAddress = address;
    }

    // Enter: the picked window, else the workspace.
    function enter() {
        if (pickedAddress !== "")
            openWindow(pickedAddress, selectedId);
        else
            go(selectedId);
    }

    // A move Hyprland refused never shows up: pick from what's there.
    property Timer followTimer: Timer {
        interval: 1000
        onTriggered: {
            if (root.following === "")
                return;
            root.following = "";
            if (root.ids.indexOf(root.selectedId) < 0)
                root.select(root.nearest(root.selectedId));
            root.pickedAddress = O.keepPick([], root.pickedAddress, root.here);
        }
    }

    function key(event) {
        const dirs = {};
        dirs[Qt.Key_Up] = dirs[Qt.Key_K] = "up";
        dirs[Qt.Key_Down] = dirs[Qt.Key_J] = "down";
        dirs[Qt.Key_Left] = dirs[Qt.Key_H] = "left";
        dirs[Qt.Key_Right] = dirs[Qt.Key_L] = "right";
        const dir = dirs[event.key];
        if (dir && (event.modifiers & Qt.AltModifier))
            insertPicked(dir);
        else if (dir && (event.modifiers & Qt.ShiftModifier))
            movePicked(dir);
        else if (dir && pickDirs.indexOf(dir) >= 0)
            stepPick(dir === "left" || dir === "up" ? -1 : 1, false);
        else if (dir)
            step(dir);
        else if (event.key === Qt.Key_Backtab)
            stepPick(-1, true);
        else if (event.key === Qt.Key_Tab)
            stepPick((event.modifiers & Qt.ShiftModifier) ? -1 : 1, true);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            enter();
        else if (event.key === Qt.Key_Escape)
            cancel();
        else
            return;
        event.accepted = true;
    }

    // When the overview lets go of the keyboard, Hyprland hands it back to
    // the window that had it and follows that window to its workspace,
    // undoing a switch asked for just before. So the switch is asked for
    // once the keyboard has been let go (10 ms was enough when tried).
    property var afterClose: null

    function closeThen(action) {
        afterClose = action;
        OverviewPanel.close();
        if (action)
            released.restart();
    }

    // The Hyprland command a close asked for is about to go out (a view that
    // animates the switch itself claims it then: WorkspaceLead.claim).
    signal dispatching()

    function runAfterClose() {
        const f = afterClose;
        afterClose = null;
        if (f) {
            dispatching();
            f();
        }
    }

    property Timer released: Timer {
        interval: 60
        onTriggered: root.runAfterClose()
    }
}
