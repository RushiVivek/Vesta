import QtQuick
import Quickshell.Hyprland
import qs.services

// What an overview view does, apart from how it's drawn: which workspace is
// selected (by id, so it survives the list changing), what the keys mean,
// and the Hyprland commands for going, focusing and moving. The focus view
// and the grid share it; each gives its own list (`ids`) and its own
// stepping (`stepper`), so a mode could redraw a view without touching this.
QtObject {
    id: root

    // The monitor the view is on (its name), and the workspaces it shows in
    // order. Set by the view.
    property string monitorName: ""
    property var ids: []
    // (index, direction) => index: how "up", "down", "left" and "right"
    // move through `ids`. A direction that goes nowhere returns `index`.
    property var stepper: (i, dir) => i

    readonly property int activeId: Hyprland.monitors.values.find(m => m.name === root.monitorName)?.activeWorkspace?.id ?? 0
    // The workspace that was showing when it opened (Esc goes back to it).
    property int startId: 0
    property int selectedId: 0
    // The card the exit zooms into: where you're going, else where you were.
    property int landingId: 0
    readonly property int index: Math.max(0, ids.indexOf(selectedId))

    // Where an id that has gone (its workspace emptied and removed) moves
    // to: the next one along, else the last.
    function nearest(id: int): int {
        const next = ids.find(i => i >= id);
        return next ?? (ids.length > 0 ? ids[ids.length - 1] : 0);
    }

    onIdsChanged: {
        if (ids.length === 0)
            return;
        if (ids.indexOf(selectedId) < 0)
            selectedId = nearest(selectedId);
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
            const f = afterClose;
            afterClose = null;
            if (f)
                f();
        }
        afterClose = null;
        startId = activeId > 0 && ids.indexOf(activeId) >= 0 ? activeId : (ids[0] ?? 0);
        selectedId = startId;
        landingId = startId;
    }

    function step(dir: string) {
        if (ids.length > 0)
            selectedId = ids[stepper(index, dir)];
    }

    function go(id: int) {
        landingId = id;
        closeThen(id !== activeId ? () => Windows.goTo(id) : null);
    }

    function openWindow(address: string, id: int) {
        landingId = id;
        closeThen(() => Windows.focus(address));
    }

    function cancel() {
        landingId = startId;
        closeThen(null);
    }

    // The most recently used window of a workspace on this monitor, "" if
    // it has none.
    function recentWindow(id: int): string {
        const here = Windows.list.filter(w => w.workspace === id && w.monitor === monitorName);
        if (here.length === 0)
            return "";
        return Windows.order.find(a => here.some(w => w.address === a)) ?? here[0].address;
    }

    // Shift+direction: the selected workspace's most recent window goes to
    // the neighbour that way. The selection stays.
    function moveRecent(dir: string) {
        const to = stepper(index, dir);
        const address = recentWindow(selectedId);
        if (to !== index && address !== "")
            Windows.moveTo(address, ids[to]);
    }

    function key(event) {
        const dirs = {};
        dirs[Qt.Key_Up] = dirs[Qt.Key_K] = "up";
        dirs[Qt.Key_Down] = dirs[Qt.Key_J] = "down";
        dirs[Qt.Key_Left] = dirs[Qt.Key_H] = "left";
        dirs[Qt.Key_Right] = dirs[Qt.Key_L] = "right";
        const dir = dirs[event.key];
        if (dir)
            (event.modifiers & Qt.ShiftModifier) ? moveRecent(dir) : step(dir);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            go(selectedId);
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

    property Timer released: Timer {
        interval: 60
        onTriggered: {
            const f = root.afterClose;
            root.afterClose = null;
            if (f)
                f();
        }
    }
}
