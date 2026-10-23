pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core
import "lib/notifs.js" as N

// Vesta as the desktop's notification server: what pops up now, the saved
// history (last 100, kept across reboots), do-not-disturb, and whether the
// history panel is open. The rules live in lib/notifs.js.
Singleton {
    id: root

    // Live notifications, i.e. the ones popping up right now, oldest first.
    // A model that updates item by item: a plain list would be rebuilt on
    // every change, recreating every popup and restarting its timeout.
    readonly property var popups: server.trackedNotifications
    // Saved entries, newest first (plain objects, see N.entryOf).
    property var history: []
    property bool dnd: false
    // Arrived since the history panel was last opened.
    property int unread: 0
    property bool historyOpen: false

    readonly property var live: server.trackedNotifications.values

    function find(id: int): var {
        return live.find(n => n.id === id) ?? null;
    }

    function isCritical(n): bool {
        return n.urgency === NotificationUrgency.Critical;
    }

    function popupTimeout(n): int {
        return N.timeoutMs(n.expireTimeout, isCritical(n));
    }

    // Left click: run the default action (the app usually comes forward),
    // then the notification is done.
    function invoke(id: int) {
        if (!N.canInvoke(live.map(n => n.id), id))
            return;
        const n = find(id);
        const action = n.actions.find(a => a.identifier === "default") ?? n.actions[0];
        if (action)
            action.invoke();
        // Some actions leave the notification open (resident ones).
        if (find(id))
            n.dismiss();
    }

    function dismiss(id: int) {
        find(id)?.dismiss();
    }

    function dismissLatest() {
        if (live.length > 0)
            live[live.length - 1].dismiss();
    }

    function removeFromHistory(id: int) {
        history = N.removeEntry(history, id);
        save();
    }

    function clearHistory() {
        history = [];
        save();
    }

    function toggleHistory() {
        // Clicking the bell while the panel is open first counts as a click
        // outside the panel (which closes it); the bell's own click then
        // arrives a moment later and must not reopen it.
        if (!historyOpen && Date.now() - closedAt < 300)
            return;
        historyOpen = !historyOpen;
        if (historyOpen)
            unread = 0;
    }

    function closeHistory() {
        if (!historyOpen)
            return;
        historyOpen = false;
        closedAt = Date.now();
    }

    property real closedAt: 0

    function toggleDnd() {
        dnd = !dnd;
        save();
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        // Popups survive a shell reload instead of vanishing mid-read.
        keepOnReload: true

        onNotification: n => {
            root.history = N.addEntry(root.history, N.entryOf(n, Date.now()));
            root.save();
            if (!root.historyOpen)
                root.unread++;
            // Tracked = kept alive and shown. Under do-not-disturb a
            // notification is only recorded, so it isn't kept.
            n.tracked = N.showPopup(root.dnd, root.isCritical(n));
        }
    }

    function save() {
        file.setText(JSON.stringify({ dnd: dnd, history: history }));
    }

    FileView {
        id: file
        path: Paths.stateDir + "/notifications.json"
        // Read before any notification arrives, so a save never overwrites
        // history that hasn't been loaded yet.
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        const text = file.text();
        history = N.load(text);
        try {
            dnd = JSON.parse(text).dnd === true;
        } catch (e) {
            dnd = false;
        }
    }
}
