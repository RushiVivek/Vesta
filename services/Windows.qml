pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "lib/notifs.js" as N
import "lib/overview.js" as O

// Every open window, for the overview and Alt+Tab. `monitor` is always the
// monitor's name; x/y are relative to that monitor.
Singleton {
    id: root

    // Bumped after Hyprland has been asked for fresh window geometry, so the
    // list below is rebuilt.
    property int rev: 0

    // [{ address, title, appClass, pid, workspace, workspaceName, monitor, x, y, w, h, floating, shown, fullscreen, toplevel }]
    // `address` has the 0x the dispatchers want. Windows Hyprland hasn't
    // reported yet (no address) are left out.
    readonly property var list: {
        root.rev;
        return Hyprland.toplevels.values.map(t => {
            const o = t.lastIpcObject ?? {};
            const address = N.windowAddress(t.address);
            const monitorName = t.monitor?.name ?? root.monitorName(o.monitor);
            const origin = root.monitorOrigin(monitorName);
            const at = o.at ?? [0, 0];
            const size = o.size ?? [0, 0];
            return {
                address: address,
                title: t.title ?? o.title ?? "",
                appClass: o.class ?? "",
                pid: o.pid ?? 0,
                workspace: t.workspace?.id ?? o.workspace?.id ?? 0,
                // "special:<name>" for a special workspace.
                workspaceName: t.workspace?.name ?? o.workspace?.name ?? "",
                monitor: monitorName,
                x: at[0] - origin.x,
                y: at[1] - origin.y,
                w: size[0],
                h: size[1],
                floating: o.floating === true,
                // false for a window its layout hides (monocle shows one).
                shown: o.visible !== false,
                // Hyprland's mode: 0 none, 1 maximized, 2 fullscreen.
                fullscreen: o.fullscreen ?? 0,
                toplevel: t
            };
        }).filter(w => w.address !== "");
    }

    // The focused window ("" on an empty workspace). From the raw event:
    // Hyprland.activeToplevel keeps the window just left when the new
    // workspace is empty.
    property string active: ""

    // Window addresses, most recently focused first.
    property var order: []

    // A fullscreen window on the workspace a monitor shows. Maximized
    // (Super+F) doesn't count, though Hyprland's hasFullscreen counts it.
    function fullscreenOn(monitor: var): bool {
        const ws = monitor?.activeWorkspace;
        if (!(ws?.hasFullscreen ?? false))
            return false;
        return root.list.some(w => w.workspace === ws.id && w.fullscreen === 2);
    }

    function monitorName(id: var): string {
        const m = Hyprland.monitors.values.find(m => m.id === id);
        return m ? m.name : "";
    }

    function monitorOrigin(name: string): var {
        const m = Hyprland.monitors.values.find(m => m.name === name);
        const o = m?.lastIpcObject ?? {};
        return { x: o.x ?? 0, y: o.y ?? 0 };
    }

    // Every regular workspace of every monitor: [{ id, monitor, windows }]
    // (windows = how many). overview.js picks the monitor it wants.
    function workspaces(): var {
        return Hyprland.workspaces.values
            .filter(ws => ws.id > 0)
            .map(ws => ({
                id: ws.id,
                monitor: ws.monitor?.name ?? "",
                windows: ws.toplevels.values.length
            }));
    }

    // A monitor's windows (special workspaces left out): addresses.
    function on(monitor: string): var {
        return root.list.filter(w => w.monitor === monitor && w.workspace > 0).map(w => w.address);
    }

    function focus(address: string) {
        AppFocus.focus(address);
    }

    // Puts a window first in `order` straight away, before Hyprland's focus
    // event arrives (Alt+Tab pressed again at once must see the switch).
    function touch(address: string) {
        if (address !== "")
            root.order = O.touch(root.order, address);
    }

    // Moves a window to a workspace without following it there.
    function moveTo(address: string, workspace: int) {
        const from = root.list.find(w => w.address === address)?.workspace ?? 0;
        Hypr.dispatch(root.moveLua(address, workspace));
        root.recaptureLater([from, workspace]);
    }

    function moveLua(address: string, workspace: int): string {
        return 'hl.dsp.window.move({ window = "address:' + address + '", workspace = ' + workspace + ', follow = false })';
    }

    // Puts `address` in a new workspace at plan.target (O.insertPlan): the
    // workspaces from there up move up one first, highest first, the window
    // itself staying behind. One eval, so the moves run in order. If the
    // workspace showing was shifted, it is followed to its new number:
    // Hyprland would otherwise keep showing the old number, now empty.
    function insert(plan: var, address: string) {
        const lines = [];
        const touched = [plan.target];
        for (const m of plan.moves) {
            for (const w of root.list)
                if (w.workspace === m.from && w.address !== address && w.workspace > 0)
                    lines.push("hl.dispatch(" + root.moveLua(w.address, m.to) + ")");
            touched.push(m.from, m.to);
        }
        const from = root.list.find(w => w.address === address)?.workspace ?? 0;
        lines.push("hl.dispatch(" + root.moveLua(address, plan.target) + ")");
        // Only if something stays there: the workspace showing held just
        // this window, and following its number would land on nothing.
        if (plan.focus > 0 && root.list.some(w => w.workspace === plan.focus - 1 && w.address !== address))
            lines.push('hl.dispatch(hl.dsp.focus({ workspace = ' + plan.focus + ' }))');
        Hypr.evalLua(lines.join("\n"));
        root.recaptureLater(touched.concat([from]));
    }

    // ── pictures after a move ──

    // { workspace id: count }, bumped once Hyprland has laid out the
    // workspaces a move touched (the one left and the one reached), so the
    // overview takes their windows' pictures again: the window left behind
    // was resized to fill the gap and its old picture no longer fits.
    property var recaptures: ({})
    property var pendingRecapture: []

    function recaptureLater(ids: var) {
        root.pendingRecapture = root.pendingRecapture.concat(ids.filter(i => i > 0));
        recaptureSoon.restart();
        recaptureLate.restart();
    }

    function recaptureNow() {
        const next = Object.assign({}, root.recaptures);
        for (const id of root.pendingRecapture)
            next[id] = (next[id] ?? 0) + 1;
        root.recaptures = next;
    }

    // Once after the layout has settled (its resize animation is short),
    // and once more late for slow apps and long animations. The geometry is
    // read again first (refresh), so tiles have their new size too.
    Timer {
        id: recaptureSoon
        interval: 250
        onTriggered: {
            root.refresh();
            root.recaptureNow();
        }
    }
    Timer {
        id: recaptureLate
        interval: 900
        onTriggered: {
            root.refresh();
            root.recaptureNow();
            root.pendingRecapture = [];
        }
    }

    function goTo(workspace: int) {
        Workspaces.focus(workspace);
    }

    function pruneOrder() {
        const alive = root.list.map(w => w.address);
        const next = O.prune(root.order, alive);
        if (next.length !== root.order.length)
            root.order = next;
    }

    // Window changes arrive as raw events; geometry needs a fresh read, which
    // is asked for once per burst.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            switch (event.name) {
            case "activewindowv2":
                root.active = N.windowAddress(event.data);
                root.focusSeen = true;
                root.touch(root.active);
                break;
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
            case "changefloatingmode":
            case "workspacev2":
            case "fullscreen":
            // Quickshell itself refreshes its monitor list on these two (it
            // handles them in its Hyprland IPC), so only the windows need a
            // re-read: docking moves them and changes the origins x/y use.
            case "monitoraddedv2":
            case "monitorremoved":
                burst.restart();
                // Not restarted: a steady stream of events still gets its
                // late read.
                if (!late.running)
                    late.start();
                break;
            }
        }
    }

    // Floating windows moved or resized send no event: a view that shows
    // geometry asks for a fresh read when it opens.
    function refresh() {
        reread();
        settle.restart();
    }

    // Window geometry is global; the monitor origins it's turned relative
    // with are read with it. Quickshell only re-reads monitors when one is
    // plugged in or out, so a monitor moved after startup (Vesta's display
    // settings apply after the shell starts) would keep its old origin and
    // every window would land off screen.
    function reread() {
        Hyprland.refreshMonitors();
        Hyprland.refreshToplevels();
    }

    Timer {
        id: burst
        interval: 40
        onTriggered: {
            root.reread();
            settle.restart();
        }
    }

    // Hyprland reports a window's geometry mid-animation: read once more
    // after its animations have had time to finish, so the overview
    // doesn't keep a half-resized window.
    Timer {
        id: late
        interval: 800
        onTriggered: {
            root.reread();
            settle.restart();
        }
    }

    // refreshToplevels answers asynchronously.
    Timer {
        id: settle
        interval: 120
        onTriggered: {
            root.rev++;
            root.pruneOrder();
        }
    }

    // Focus events only tell what happens from now on: the order before
    // the shell started comes from Hyprland's focus history, read once.
    Process {
        id: history
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let clients = [];
                try {
                    clients = JSON.parse(text);
                } catch (e) {}
                clients = clients.map(c => ({ address: N.windowAddress(c.address), focusHistoryID: c.focusHistoryID }));
                root.order = O.withHistory(root.order, clients);
            }
        }
    }

    // Hyprland.activeToplevel is still null this early, so the focused window
    // at startup is asked for once; a focus event that beats the reply wins.
    property bool focusSeen: false

    Process {
        id: activeNow
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.focusSeen)
                    return;
                let w = null;
                try {
                    w = JSON.parse(text);
                } catch (e) {}
                root.active = w ? N.windowAddress(w.address) : "";
                root.touch(root.active);
            }
        }
    }

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        settle.restart();
        activeNow.running = true;
        history.running = true;
    }
}
