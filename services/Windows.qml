pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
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

    // [{ address, title, appClass, workspace, monitor, x, y, w, h, toplevel }]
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
                workspace: t.workspace?.id ?? o.workspace?.id ?? 0,
                monitor: monitorName,
                x: at[0] - origin.x,
                y: at[1] - origin.y,
                w: size[0],
                h: size[1],
                toplevel: t
            };
        }).filter(w => w.address !== "");
    }

    // Window addresses, most recently focused first.
    property var order: []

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

    function focus(address: string) {
        AppFocus.focus(address);
    }

    // Moves a window to a workspace without following it there.
    function moveTo(address: string, workspace: int) {
        Hypr.dispatch('hl.dsp.window.move({ window = "address:' + address + '", workspace = ' + workspace + ', follow = false })');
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
            case "activewindowv2": {
                const address = N.windowAddress(event.data);
                if (address !== "")
                    root.order = O.touch(root.order, address);
                break;
            }
            case "windowtitlev2":
                burst.restart();
                break;
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
            case "changefloatingmode":
            case "workspacev2":
            case "fullscreen":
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
        Hyprland.refreshToplevels();
        settle.restart();
    }

    Timer {
        id: burst
        interval: 40
        onTriggered: {
            Hyprland.refreshToplevels();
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
            Hyprland.refreshToplevels();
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

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        settle.restart();
        const active = Hyprland.activeToplevel;
        const address = active ? N.windowAddress(active.address) : "";
        if (address !== "")
            order = O.touch(order, address);
    }
}
