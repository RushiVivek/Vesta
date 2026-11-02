pragma Singleton

import QtQuick
import Quickshell
import "lib/launcher.js" as L

// Which launcher form is open ("" closed, "spotlight", "grid") and the text
// typed into it, which both forms share. Lives in services so anything can
// open it; it starts nothing by itself.
//
// Hyprland hands the keyboard back to the window underneath when another
// Vesta panel goes away while the launcher holds it. So opening the launcher
// closes the other panels and, if one was on screen, shows the launcher only
// once it is gone (`showing`); and a row that opens a panel runs only once
// the launcher is gone (`closeThen`).
Singleton {
    id: root

    property string view: ""
    property string query: ""
    // Open, but waiting for another panel to finish going.
    property bool waiting: false
    readonly property bool showing: view !== "" && !waiting

    // Same key closes, the other key switches form (keeping the text).
    function toggle(asked: string) {
        // Same click-outside guard as PowerPanel: the key that opened it
        // arrives just after the grab cleared.
        if (view === "" && Date.now() - closedAt < 300)
            return;
        const next = L.nextView(view, asked);
        if (next === "") {
            close();
            return;
        }
        if (view === "") {
            query = "";
            waiting = closeOthers();
            if (waiting)
                settle.restart();
        }
        view = next;
    }

    function close() {
        if (view === "")
            return;
        view = "";
        waiting = false;
        closedAt = Date.now();
    }

    // Closes the launcher, then runs `act` once it has gone.
    function closeThen(act) {
        close();
        pending = act;
        after.restart();
    }

    // Closes every other Vesta panel; true if one was (or still is) on screen.
    function closeOthers(): bool {
        const panels = [SettingsPanel, PowerPanel, QuickSettings, WallpaperPanel];
        const anyOpen = panels.some(p => p.open) || OverviewPanel.view !== "";
        const lastClosed = Math.max(...panels.map(p => p.closedAt));
        for (const p of panels)
            p.close();
        OverviewPanel.close();
        return L.mustWait(anyOpen, lastClosed, Date.now());
    }

    property real closedAt: 0
    property var pending: null

    property Timer settle: Timer {
        interval: L.SETTLE_MS
        onTriggered: root.waiting = false
    }

    property Timer after: Timer {
        interval: L.SETTLE_MS
        onTriggered: {
            const act = root.pending;
            root.pending = null;
            if (act)
                act();
        }
    }
}
