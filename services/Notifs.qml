pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core
import "lib/notifs.js" as N
import "lib/schedule.js" as Schedule

// Vesta as the desktop's notification server: what pops up now, the saved
// history (last 100, kept across reboots), do-not-disturb, and whether the
// history panel is open. The rules live in lib/notifs.js.
Singleton {
    id: root

    // Live notifications, oldest first. They stay live (so a history click
    // can still run their action) until their history entry is removed or
    // the app closes them; `popping` says which are popping up right now.
    // A model that updates item by item: a plain list would be rebuilt on
    // every change, recreating every popup and restarting its timeout.
    readonly property var popups: server.trackedNotifications
    // key -> true for notifications currently showing as a popup.
    property var popping: ({})
    readonly property bool anyPopping: Object.keys(popping).length > 0
    // Ids restart each time the server starts; this tells sessions apart.
    readonly property string session: String(Date.now())
    // Saved entries, newest first (plain objects, see N.entryOf).
    property var history: []
    // App names found in history, sorted (for the Settings mute list).
    readonly property var appsSeen: N.appsSeen(history)
    property bool dnd: false
    // Arrived since the history panel was last opened.
    property int unread: 0
    property bool historyOpen: false

    readonly property var live: server.trackedNotifications.values

    function keyOf(n): string {
        return N.keyOf(session, n.id);
    }

    function find(key: string): var {
        return live.find(n => keyOf(n) === key) ?? null;
    }

    function isPopping(key: string): bool {
        return popping[key] === true;
    }

    function pop(key: string) {
        const next = Object.assign({}, popping);
        next[key] = true;
        popping = next;
    }

    // Hide the popup; the notification stays clickable in history.
    function unpop(key: string) {
        if (!isPopping(key))
            return;
        const next = Object.assign({}, popping);
        delete next[key];
        popping = next;
    }

    function isCritical(n): bool {
        return n.urgency === NotificationUrgency.Critical;
    }

    // A fullscreen window on the monitor you're using.
    readonly property bool fullscreen: Hyprland.focusedMonitor?.activeWorkspace?.hasFullscreen ?? false

    // Quiet: no popup for this one (do-not-disturb, a muted app, or
    // fullscreen when asked for). It still goes to history; critical ones
    // still pop up, see N.showPopup.
    function isQuiet(n): bool {
        return dnd || Settings.mutedApps.indexOf(n.appName) !== -1 || (Settings.dndFullscreen && fullscreen);
    }

    // `n` can briefly be null while a popup is torn down.
    function popupTimeout(n): int {
        return n ? N.timeoutMs(n.expireTimeout, isCritical(n), Settings.notifTimeout * 1000) : 0;
    }

    // Left click: run the default action (the app usually comes forward);
    // then the notification is done. Without a default action it's just
    // closed: other actions may be "Delete" or "Decline".
    function invoke(key: string) {
        if (!N.canInvoke(live.map(n => keyOf(n)), key))
            return;
        const n = find(key);
        N.defaultAction(n.actions)?.invoke();
        // Some actions leave the notification open (resident ones).
        if (find(key))
            n.dismiss();
    }

    // Timeout: the popup goes; the notification stays clickable in history.
    function hide(key: string) {
        unpop(key);
    }

    // Right click: closes the notification for good (the app is told), so
    // its history entry stays as a record but no longer runs anything.
    function dismiss(key: string) {
        unpop(key);
        find(key)?.dismiss();
    }

    // The keybind: hides the newest popup, like a timeout would.
    function dismissLatest() {
        const showing = live.filter(n => isPopping(keyOf(n)));
        if (showing.length > 0)
            unpop(keyOf(showing[showing.length - 1]));
    }

    function removeFromHistory(key: string) {
        find(key)?.dismiss();
        history = N.removeEntry(history, key);
        save();
    }

    function clearHistory() {
        for (const n of live.slice())
            n.dismiss();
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
            n.tracked = true;
            const key = root.keyOf(n);
            root.history = N.addEntry(root.history, N.entryOf(n, Date.now(), root.session));
            root.save();
            if (!root.historyOpen)
                root.unread++;
            if (N.showPopup(root.isQuiet(n), root.isCritical(n)))
                root.pop(key);
            n.closed.connect(() => root.unpop(key));
            // History keeps 100; notifications that fell off it are let go.
            const kept = root.history.map(e => e.key);
            for (const old of root.live.slice()) {
                if (kept.indexOf(root.keyOf(old)) === -1)
                    old.dismiss();
            }
        }
    }

    // The do-not-disturb schedule: DND goes on at "from" and off at "to"; a
    // manual toggle holds until the next of those.
    // `ahead` looks a moment into the future: a timer can wake a few ms
    // before the boundary it was set for.
    function applySchedule(ahead = 0) {
        if (!Settings.dndSchedule)
            return;
        const now = new Date(Date.now() + ahead);
        const on = Schedule.inWindow(Settings.dndFrom, Settings.dndTo, now.getHours() * 60 + now.getMinutes());
        if (dnd !== on) {
            dnd = on;
            save();
        }
    }

    // Wakes at the next boundary, only while the schedule is on. `arm` sets
    // it up (or stops it) and runs after each wake and whenever the
    // schedule changes.
    Timer {
        id: boundary
        function arm() {
            if (!Settings.dndSchedule) {
                stop();
                return;
            }
            interval = Schedule.msToNextBoundary(Settings.dndFrom, Settings.dndTo, new Date());
            restart();
        }
        onTriggered: {
            root.applySchedule(1000);
            arm();
        }
    }

    // Any change to the schedule: apply it now and re-arm the timer.
    function scheduleChanged() {
        applySchedule();
        boundary.arm();
    }

    Connections {
        target: Settings
        function onDndScheduleChanged() { root.scheduleChanged(); }
        function onDndFromChanged() { root.scheduleChanged(); }
        function onDndToChanged() { root.scheduleChanged(); }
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
        scheduleChanged();
    }
}
