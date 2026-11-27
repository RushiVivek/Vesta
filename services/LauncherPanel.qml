pragma Singleton

import QtQuick
import Quickshell
import qs.core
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
    // Why the forms' surfaces show or hide (L.formReason), set before `view`.
    property string formReason: ""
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
        formReason = L.formReason(view, next);
        view = next;
    }

    function close() {
        if (view === "")
            return;
        formReason = L.formReason(view, "");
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

    // How long a closed panel takes to go (the overview is slower at low
    // motion speeds).
    readonly property int settleMs: L.settleMs(Settings.motionSpeed)

    // Closes every other Vesta panel that takes the keyboard; true if one
    // was (or still is) on screen. Popups and the OSD never hold the
    // keyboard, so they don't matter. Notifs is only read when notifications
    // are installed: reading it starts the notification server.
    function closeOthers(): bool {
        const hasNotifs = Registry.components.indexOf("notifications") !== -1;
        const anyOpen = SettingsPanel.open || PowerPanel.open || QuickSettings.open || WallpaperPanel.open
            || OverviewPanel.view !== "" || SysmonPanel.open || PhonePanel.centre || PhonePanel.focused
            || (hasNotifs && Notifs.historyOpen) || SpecialsPanel.open;
        const lastClosed = Math.max(SettingsPanel.closedAt, PowerPanel.closedAt, QuickSettings.closedAt,
            WallpaperPanel.closedAt, OverviewPanel.closedAt, SysmonPanel.closedAt, PhonePanel.closedAt,
            hasNotifs ? Notifs.closedAt : 0, SpecialsPanel.closedAt);
        SettingsPanel.close();
        PowerPanel.close();
        QuickSettings.close();
        WallpaperPanel.close();
        OverviewPanel.close();
        SysmonPanel.close();
        // A docked phone stays docked; it only lets go of the keyboard.
        PhonePanel.close();
        if (hasNotifs)
            Notifs.closeHistory();
        SpecialsPanel.close();
        return L.mustWait(anyOpen, lastClosed, Date.now(), settleMs);
    }

    property real closedAt: 0
    property var pending: null

    property Timer settle: Timer {
        interval: root.settleMs
        onTriggered: root.waiting = false
    }

    property Timer after: Timer {
        interval: root.settleMs
        onTriggered: {
            const act = root.pending;
            root.pending = null;
            if (act)
                act();
        }
    }
}
