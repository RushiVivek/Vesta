import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// What Alt+Tab does, apart from how it's drawn: which windows it offers and
// which one is picked, what the keys mean, and the switch itself. AltTab.qml
// is only the window, the delay before the popup and the drawing, so a mode
// could redraw it without touching this.
QtObject {
    id: root

    readonly property bool open: OverviewPanel.view === "alttab"

    // Set on opening and kept after it closes, so the exit still draws on
    // the same screen.
    property string monitorName: ""
    // "all" (every window on this monitor) or "workspace"; starts from the
    // setting on every opening, backtick flips it for this opening only.
    property string scope: "all"
    // The windows offered, most recently used first, taken when it opens
    // (and again when the scope flips), and which one is picked.
    property var addresses: []
    property int index: 0

    readonly property int activeId: Hyprland.monitors.values.find(m => m.name === root.monitorName)?.activeWorkspace?.id ?? 0

    // Just before a new opening takes its list (the view drops what it
    // still draws from the last one), and once it is open.
    signal starting()
    signal started()

    // The special workspace shown on `monitor` (its id), 0 if none.
    function shownSpecialId(monitor: string): int {
        const name = Specials.shownOn(monitor);
        if (name === "")
            return 0;
        return Hyprland.workspaces.values.find(w => w.name === "special:" + name)?.id ?? 0;
    }

    // A window in a special workspace not shown here: that workspace is
    // brought to this monitor first (focusing alone may show it where it was
    // last shown).
    function switchTo(address: string) {
        const w = Windows.list.find(x => x.address === address);
        const special = Specials.shownOn(monitorName);
        const name = String(w?.workspaceName ?? "");
        if (name.indexOf("special:") === 0 && name.slice(8) !== special)
            Specials.toggle(name.slice(8));
        Windows.focus(address);
    }

    function snapshot() {
        addresses = O.switcherList(Windows.order, Windows.list, monitorName, activeId, scope, shownSpecialId(monitorName));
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
        closeThen(address !== "" ? () => root.switchTo(address) : null);
    }

    function cancel() {
        if (open)
            closeThen(null);
    }

    function flipScope() {
        scope = scope === "all" ? "workspace" : "all";
        snapshot();
    }

    function start(step: int) {
        // The focus view or the grid holds the screen: leave it be.
        if (OverviewPanel.view !== "")
            return;
        // The background-apps menu or the layout picker gives way.
        SpecialsPanel.close();
        // A switch still waiting to be made happens now, so this opening
        // starts from it.
        if (released.running) {
            released.stop();
            runAfterClose();
        }
        const monitor = Hyprland.focusedMonitor?.name ?? "";
        const startScope = O.normalize({ altTabScope: Settings.altTabScope }).altTabScope;
        const ws = Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace?.id ?? 0;
        const list = O.switcherList(Windows.order, Windows.list, monitor, ws, startScope, shownSpecialId(monitor));
        if (list.length === 0)
            return;
        starting();
        monitorName = monitor;
        scope = startScope;
        addresses = list;
        // Backwards from closed: start from the least recently used.
        // firstPick skips the window in use. From an empty workspace there is
        // none: list[0] is the window just left, and is the right pick.
        const inUse = Windows.active;
        index = step < 0 ? O.cycle(0, list.length, -1) : list[0] === inUse ? O.firstPick(list) : 0;
        OverviewPanel.toggle("alttab");
        started();
    }

    // ── keys, while it holds the keyboard ──

    function key(event) {
        event.accepted = true;
        // Alt is up: its release was missed (a very fast flick). Esc still
        // means "don't switch"; any other key finishes the switch.
        if (!(event.modifiers & Qt.AltModifier))
            event.key === Qt.Key_Escape ? cancel() : release();
        else if (event.key === Qt.Key_Tab)
            next();
        else if (event.key === Qt.Key_Backtab)
            back();
        else if (event.key === Qt.Key_QuoteLeft)
            flipScope();
        else if (event.key === Qt.Key_Escape)
            cancel();
    }

    function keyReleased(event) {
        if (event.key === Qt.Key_Alt) {
            event.accepted = true;
            release();
        }
    }

    // A window that goes while it's open leaves the list.
    property Connections windows: Connections {
        target: Windows

        function onListChanged() {
            if (!root.open)
                return;
            const r = O.prunePick(root.addresses, root.index, Windows.list.map(w => w.address));
            if (r.list.length === root.addresses.length)
                return;
            root.addresses = r.list;
            root.index = r.index;
        }
    }

    // ── closing ──

    // When the switcher lets go of the keyboard, Hyprland hands it back to
    // the window that had it, which would undo a switch asked for just
    // before. So the switch is asked for once the keyboard has been let go
    // (as in OverviewControl).
    property var afterClose: null

    function closeThen(action) {
        afterClose = action;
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

    property Timer released: Timer {
        interval: 60
        onTriggered: root.runAfterClose()
    }
}
