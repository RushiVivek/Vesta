pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/ics.js" as I

// The phone's calendar: one .ics file per event in
// ~/.local/share/vesta/calendar (the layout vdirsyncer syncs, so CalDAV can
// be added later without moving anything). The folder is watched, so events
// written by other tools show up on their own. Reminders become
// notifications while the shell runs; one whose time passed while asleep
// or with the shell down isn't shown late.
//
// Editing an event someone else wrote only replaces the lines Vesta owns
// (title, times, reminder); attendees, repeat rules and the rest stay.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/vesta/calendar"

    // Every readable event, each with its `path`.
    property var events: []
    // The files as read, by path: editing keeps their other lines.
    property var raws: ({})

    // The app's state, kept here so pinning the phone loses nothing: the
    // day picked, and the event being edited (null = none).
    property date selected: new Date()
    property var draft: null

    // A blank event on `day`, 9–10 in the morning.
    function newDraft(day: date): var {
        const y = day.getFullYear(), m = day.getMonth(), d = day.getDate();
        return { uid: I.newUid(), summary: "", start: new Date(y, m, d, 9), end: new Date(y, m, d, 10), allDay: false, reminder: -1, recurring: false, path: "" };
    }

    function editDraft(ev: var): var {
        return Object.assign({}, ev, { start: new Date(ev.start), end: new Date(ev.end) });
    }

    // Writes a new or changed event (one write at a time, through stdin, so
    // no title ever lands on a command line).
    function save(ev: var) {
        const path = ev.path !== "" ? ev.path : dir + "/" + ev.uid.replace(/[^A-Za-z0-9@._-]/g, "_") + ".ics";
        if (!I.isEventPath(path, dir))
            return;
        const text = ev.path !== "" && raws[ev.path] !== undefined ? I.update(raws[ev.path], ev, Date.now()) : I.serialize(ev, Date.now());
        queue = queue.concat([{ path: path, text: text }]);
        nextWrite();
    }

    function remove(ev: var) {
        if (I.isEventPath(ev.path, dir))
            Quickshell.execDetached(["rm", "--", ev.path]);
    }

    property var queue: []

    function nextWrite() {
        if (writer.running || queue.length === 0)
            return;
        const w = queue[0];
        queue = queue.slice(1);
        writer.command = ["sh", "-c", 'cat > "$1.tmp" && mv -- "$1.tmp" "$1"', "sh", w.path];
        writer.stdinEnabled = true;
        writer.running = true;
        writer.write(w.text);
        writer.stdinEnabled = false;
    }

    Process {
        id: writer
        onExited: Qt.callLater(root.nextWrite)
    }

    // ── Reading the folder ──

    function relist() {
        if (!lister.running)
            lister.running = true;
        else
            relistAgain = true;
    }
    property bool relistAgain: false

    Process {
        id: lister
        command: ["sh", "-c", 'for f in "$1"/*.ics; do [ -f "$f" ] || continue; printf "%s\\0" "$f"; tr -d "\\000" < "$f"; printf "\\0"; done', "sh", root.dir]
        stdout: StdioCollector {
            id: listed
        }
        onExited: {
            const evs = [], raw = {};
            for (const f of I.splitListing(listed.text)) {
                if (!I.isEventPath(f.path, root.dir))
                    continue;
                const e = I.parse(f.text);
                if (e === null)
                    continue;
                e.path = f.path;
                evs.push(e);
                raw[f.path] = f.text;
            }
            root.raws = raw;
            root.events = evs;
            root.armReminder();
            if (root.relistAgain) {
                root.relistAgain = false;
                root.relist();
            }
        }
    }

    // Any change in the folder re-reads it once things are quiet.
    Process {
        id: watcher
        command: ["inotifywait", "-m", "-q", "-e", "close_write,moved_to,moved_from,delete,create", root.dir]
        stdout: SplitParser {
            onRead: settle.restart()
        }
        onExited: rewatch.start()
    }
    Timer {
        id: settle
        interval: 300
        onTriggered: root.relist()
    }
    // inotifywait gone (missing, or the folder vanished): try again later.
    Timer {
        id: rewatch
        interval: 30000
        onTriggered: root.start()
    }

    // ── Reminders ──

    property real lastCheck: Date.now()

    function armReminder() {
        const t = Date.now();
        let next = t + 3600000;
        for (const e of events) {
            const at = I.reminderAt(e);
            if (at > lastCheck)
                next = Math.min(next, at);
        }
        reminder.interval = Math.max(200, Math.min(3600000, next - t + 50));
        reminder.restart();
    }

    function checkReminders() {
        const t = Date.now();
        for (const e of events) {
            const at = I.reminderAt(e);
            if (at > lastCheck && at <= t && t - at <= 60000)
                Quickshell.execDetached(["notify-send", "-a", "Vesta", "-i", "x-office-calendar", e.summary !== "" ? e.summary : "(No title)", whenText(e, t)]);
        }
        lastCheck = t;
        armReminder();
    }

    // "9:00 AM · in 15 min", "9:00 AM · now", "All day · tomorrow".
    function whenText(e: var, t: real): string {
        const mins = Math.round((e.start.getTime() - t) / 60000);
        const time = e.allDay ? "All day" : Qt.formatTime(e.start, Settings.clock24h ? "HH:mm" : "h:mm AP");
        if (e.allDay)
            return time + (mins >= 720 ? " · tomorrow" : " · today");
        return time + (mins <= 0 ? " · now" : mins < 60 ? " · in " + mins + " min" : mins < 1440 ? " · in " + Math.round(mins / 60) + " h" : " · " + Qt.formatDate(e.start, "ddd d MMM"));
    }

    Timer {
        id: reminder
        onTriggered: root.checkReminders()
    }

    // ── Start ──

    function start() {
        mkdir.running = true;
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: {
            root.relist();
            watcher.running = true;
        }
    }

    Component.onCompleted: start()
}
