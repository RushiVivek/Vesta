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
        if (key in leftBy) {
            const reasons = Object.assign({}, leftBy);
            delete reasons[key];
            leftBy = reasons;
        }
        const next = Object.assign({}, popping);
        next[key] = true;
        popping = next;
    }

    // Why each popup left (see N.leave), read by its exit animation. Set
    // before the popup stops popping; only live or popping ones are kept.
    property var leftBy: ({})

    function leaveAs(key: string, reason: string) {
        const keep = N.keepReasons(leftBy, live.map(n => keyOf(n)), Object.keys(popping));
        leftBy = N.leave(keep, key, reason);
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

    // A fullscreen window on the monitor you're using (maximized doesn't count).
    readonly property bool fullscreen: Windows.fullscreenOn(Hyprland.focusedMonitor)

    // A hand edit could make it anything; a bad one mutes nothing.
    readonly property var mutedApps: Array.isArray(Settings.mutedApps) ? Settings.mutedApps : []

    // Quiet: no popup for this one (do-not-disturb, a muted app, or
    // fullscreen when asked for). It still goes to history; critical ones
    // still pop up, see N.showPopup.
    function isQuiet(n): bool {
        return dnd || mutedApps.indexOf(n.appName) !== -1 || (Settings.dndFullscreen && fullscreen);
    }

    // `n` can briefly be null while a popup is torn down.
    function popupTimeout(n): int {
        return n ? N.timeoutMs(n.expireTimeout, isCritical(n), Settings.notifTimeout * 1000) : 0;
    }

    // Left click: run the default action, bring the app's window forward
    // (and its workspace, see AppFocus), and the notification is done.
    // Without a default action it's just closed: other actions may be
    // "Delete" or "Decline". An old history entry (from before a restart)
    // can't run its action any more, but still brings its app forward.
    function invoke(key: string) {
        if (!N.canInvoke(live.map(n => keyOf(n)), key)) {
            const entry = history.find(e => e.key === key);
            if (entry)
                AppFocus.bringForward("", entry.appName);
            return;
        }
        const n = find(key);
        leaveAs(key, "clicked");
        // Read before the action runs: it may close the notification.
        const entry = n.desktopEntry;
        const app = n.appName;
        AppFocus.bringForward(entry, app);
        N.defaultAction(n.actions)?.invoke();
        // Some actions leave the notification open (resident ones): close it
        // once its popup has played its exit.
        if (find(key)) {
            unpop(key);
            closeAfterExit(key);
        }
    }

    // The keybind / IPC: like clicking the newest notification still live.
    function invokeLatest() {
        if (live.length > 0)
            invoke(keyOf(live[live.length - 1]));
    }

    // Timeout: the popup goes; the notification stays clickable in history.
    function hide(key: string) {
        leaveAs(key, "timeout");
        unpop(key);
    }

    // Right click: closes the notification for good (the app is told), so
    // its history entry stays as a record but no longer runs anything.
    function dismiss(key: string) {
        leaveAs(key, "clicked");
        const showing = isPopping(key);
        unpop(key);
        if (showing)
            closeAfterExit(key);
        else
            find(key)?.dismiss();
    }

    // Closing a notification removes its popup at once, exit and all; one
    // that's leaving on screen is closed once its exit has played (the
    // mode's longest, at Motion speed).
    property var closing: ({})

    function closeAfterExit(key: string) {
        const speed = Math.max(0.5, Math.min(2, Number(Settings.motionSpeed) || 1));
        closing = N.closeLater(closing, key, Date.now(), (Mode.resolved("lingerMs") ?? 300) / speed);
    }

    Timer {
        interval: 50
        repeat: true
        running: Object.keys(root.closing).length > 0
        onTriggered: {
            const r = N.dueCloses(root.closing, Date.now());
            root.closing = r.pending;
            for (const k of r.due)
                root.find(k)?.dismiss();
        }
    }

    // The keybind: hides the newest popup, like a timeout would.
    function dismissLatest() {
        const showing = live.filter(n => isPopping(keyOf(n)));
        if (showing.length > 0) {
            const key = keyOf(showing[showing.length - 1]);
            leaveAs(key, "timeout");
            unpop(key);
        }
    }

    function removeFromHistory(key: string) {
        find(key)?.dismiss();
        history = N.removeEntry(history, key);
        save();
    }

    function clearHistory() {
        for (const n of live.slice()) {
            const key = keyOf(n);
            leaveAs(key, "cleared");
            if (isPopping(key)) {
                unpop(key);
                closeAfterExit(key);
            } else {
                n.dismiss();
            }
        }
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
            n.closed.connect(() => {
                // Closed by its app, unless something above said why first.
                root.leaveAs(key, "closed");
                root.unpop(key);
            });
            // History keeps 100; notifications that fell off it are let go.
            const kept = root.history.map(e => e.key);
            for (const old of root.live.slice()) {
                if (kept.indexOf(root.keyOf(old)) === -1)
                    old.dismiss();
            }
        }
    }

    // The do-not-disturb schedule: DND goes on at "from" and off at "to"; a
    // manual toggle holds until the next of those. Polled like night light's
    // (services/NightLight.qml): every 30 s while on, once settings.json is
    // loaded, and applied at once on a start or a schedule change.
    property var lastInWindow: null

    function pollSchedule() {
        if (!Settings.ready || !Settings.dndSchedule)
            return;
        const p = Schedule.poll(lastInWindow, Settings.dndFrom, Settings.dndTo, new Date());
        lastInWindow = p.last;
        if (p.set !== null && dnd !== p.set) {
            dnd = p.set;
            save();
        }
    }

    function scheduleChanged() {
        lastInWindow = null;
        pollSchedule();
    }

    Timer {
        interval: 30000
        repeat: true
        running: Settings.ready && Settings.dndSchedule
        onTriggered: root.pollSchedule()
    }

    Connections {
        target: Settings
        function onReadyChanged() { root.scheduleChanged(); }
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
