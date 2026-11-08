import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services
import "../../services/lib/specials.js" as S

// What the layout picker (SUPER+Alt+Tab) does, apart from how it's drawn:
// which workspace it changes, which layout is picked, the keys, and applying
// it. Like Alt+Tab: Tab steps while SUPER+Alt are held, letting go applies,
// Esc cancels, and a quick tap applies the next layout without anything
// showing. The choice lasts until Hyprland reloads.
QtObject {
    id: root

    // Open (SpecialsPanel.picker); it takes the keyboard once any panel it
    // closed has gone (`waiting`). Another panel opening closes it.
    readonly property bool open: SpecialsPanel.picker
    property bool waiting: false
    readonly property bool grabbing: open && !waiting
    property string monitorName: ""
    // The rule target (S.layoutRuleTarget) taken on opening.
    property string target: ""
    property int index: 0

    signal started()

    // target -> the layout last applied there; a runtime rule doesn't show up
    // in Quickshell's workspace data until it re-reads it. Hyprland drops
    // runtime rules on reload, so this is cleared then.
    property var known: ({})

    function currentOf(ws, target: string): string {
        return root.known[target] ?? ws?.lastIpcObject?.tiledLayout ?? "dwindle";
    }

    function start(step: int) {
        const monitor = Hyprland.focusedMonitor;
        if (!monitor)
            return;
        const special = Specials.shownOn(monitor.name);
        const ws = special !== ""
            ? Hyprland.workspaces.values.find(w => w.name === "special:" + special)
            : monitor.activeWorkspace;
        const name = special !== "" ? "special:" + special : (ws?.name ?? "");
        if (name === "")
            return;
        monitorName = monitor.name;
        target = S.layoutRuleTarget(name, ws?.id ?? 0);
        index = S.layoutIndex(currentOf(ws, target), step);
        Hyprland.refreshWorkspaces();
        waiting = SpecialsPanel.claim("picker");
        if (waiting)
            settle.restart();
        else
            started();
    }

    property Timer settle: Timer {
        interval: LauncherPanel.settleMs
        onTriggered: {
            root.waiting = false;
            if (root.open)
                root.started();
        }
    }

    function finish() {
        settle.stop();
        waiting = false;
        SpecialsPanel.close();
    }

    // ── called over IPC ──

    function next() {
        if (open)
            index = (index + 1) % S.LAYOUTS.length;
        else
            start(1);
    }

    function back() {
        if (open)
            index = (index - 1 + S.LAYOUTS.length) % S.LAYOUTS.length;
        else
            start(-1);
    }

    function release() {
        if (!open)
            return;
        const layout = S.LAYOUTS[index];
        const target = root.target;
        finish();
        const k = Object.assign({}, root.known);
        k[target] = layout;
        root.known = k;
        Hypr.evalLua('hl.workspace_rule({ workspace = "' + target + '", layout = "' + layout + '" })');
    }

    function cancel() {
        finish();
    }

    // ── keys, while it holds the keyboard ──

    readonly property int held: Qt.MetaModifier | Qt.AltModifier

    function key(event) {
        event.accepted = true;
        // SUPER and Alt both up: a release was missed (a very fast flick).
        // Esc still means "leave it"; any other key applies.
        if (!(event.modifiers & held))
            event.key === Qt.Key_Escape ? cancel() : release();
        else if (event.key === Qt.Key_Tab)
            next();
        else if (event.key === Qt.Key_Backtab)
            back();
        else if (event.key === Qt.Key_Escape)
            cancel();
    }

    function keyReleased(event) {
        const k = event.key;
        if (k === Qt.Key_Alt || k === Qt.Key_Meta || k === Qt.Key_Super_L || k === Qt.Key_Super_R) {
            event.accepted = true;
            release();
        }
    }

    property Connections hypr: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.known = ({});
        }
    }
}
