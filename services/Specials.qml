pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "lib/specials.js" as S

// Special workspaces: background apps (each in `special:<name>`, kept there),
// minimised (`special:minimized`) and the scratchpad (`special:scratchpad`).
// The decisions are in specials.js; this does the dispatching. Lives in
// services so the launcher, Settings and Alt+Tab can use it; the keep-in-place
// rule only runs while the `specials` component sets `keeping`.
Singleton {
    id: root

    readonly property var apps: S.normalizeApps(Settings.specialApps)

    // Set by components/specials: background-app windows out of place are
    // moved home.
    property bool keeping: false

    // Monitor name -> special workspace name shown there ("" or absent: none).
    property var shown: ({})

    function shownOn(monitor: string): string {
        return root.shown[monitor] ?? "";
    }

    function focusedMonitor(): string {
        return Hyprland.focusedMonitor?.name ?? "";
    }

    // Shows / hides `special:<name>` on the focused monitor.
    function toggle(name: string) {
        Hypr.dispatch('hl.dsp.workspace.toggle_special("' + name + '")');
    }

    // `workspace`: "special:<name>" or a regular workspace id.
    function moveTo(address: string, workspace: var) {
        const ws = typeof workspace === "number" ? String(workspace) : '"' + workspace + '"';
        Hypr.dispatch('hl.dsp.window.move({ window = "address:' + address + '", workspace = ' + ws + ', follow = false })');
    }

    // SUPER+H: minimise the focused window, or put one back from minimised
    // onto the regular workspace under it.
    // SUPER+H ("minimized") and SUPER+Shift+S ("scratchpad"): send the
    // focused window to that special workspace, or put one back from it onto
    // the regular workspace under it.
    function sendOrRestore(special: string) {
        const win = Windows.list.find(w => w.address === Windows.active) ?? null;
        const regular = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0;
        const act = S.hideAction(win, regular, special);
        if (!act)
            return;
        if (act.kind === "send") {
            moveTo(win.address, "special:" + special);
            return;
        }
        if (act.workspace <= 0)
            return;
        moveTo(win.address, act.workspace);
        if (shownOn(focusedMonitor()) === special)
            toggle(special);
        Windows.focus(win.address);
    }

    // A background app from the menu or the launcher. One without a command
    // is never started: its special workspace just shows.
    function pick(name: string) {
        const app = root.apps.find(a => a.name === name);
        if (!app)
            return;
        const plan = S.pickPlan(app, Windows.list, shownOn(focusedMonitor()));
        if (plan.start && app.command !== "")
            Quickshell.execDetached(["sh", "-c", app.command]);
        if (plan.fetch !== "")
            moveTo(plan.fetch, "special:" + name);
        if (plan.toggle)
            toggle(name);
    }

    // ── keeping background apps home ──

    // address -> time a move was asked for, so one in flight isn't repeated
    // on every list change before Hyprland reports it done.
    property var asked: ({})

    function keep() {
        if (!root.keeping || root.apps.length === 0)
            return;
        const now = Date.now();
        const next = {};
        for (const s of S.strays(Windows.list, root.apps)) {
            const at = root.asked[s.address] ?? 0;
            if (now - at < 1500) {
                next[s.address] = at;
                continue;
            }
            next[s.address] = now;
            moveTo(s.address, "special:" + s.name);
        }
        root.asked = next;
    }

    onKeepingChanged: keep()
    onAppsChanged: keep()

    property Connections windows: Connections {
        target: Windows
        function onListChanged() {
            root.keep();
        }
    }

    // ── which special workspace each monitor shows ──

    property Connections hypr: Connections {
        target: Hyprland
        function onRawEvent(event) {
            // "activespecial>>special:name,monitor" ("" name: hidden).
            if (event.name !== "activespecial")
                return;
            const data = event.data;
            const comma = data.lastIndexOf(",");
            if (comma < 0)
                return;
            const next = Object.assign({}, root.shown);
            next[data.slice(comma + 1)] = S.specialOf(data.slice(0, comma));
            root.shown = next;
        }
    }

    // What's shown already when the shell starts.
    property Process monitors: Process {
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = {};
                    for (const m of JSON.parse(text))
                        next[m.name] = S.specialOf(m.specialWorkspace?.name ?? "");
                    root.shown = Object.assign(next, root.shown);
                } catch (e) {
                    console.warn("Specials: could not read hyprctl monitors:", e);
                }
            }
        }
    }
}
