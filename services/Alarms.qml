pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/clock.js" as C

// The Clock app's live side: alarms, one countdown timer, a stopwatch and a
// pomodoro. They keep going while the phone is closed (for as long as the
// shell runs); nothing here polls: one timer is aimed at the next thing due.
//
// Ringing: a looping sound and a critical notification with Stop / Snooze,
// until answered here or in the phone. Unanswered for a minute, an alarm
// snoozes itself (as long as and as often as the alarm says; by default
// Settings.alarmSnoozeLimit times, 0 = forever) and a
// timer goes quiet. Anything due while the machine slept or the shell was
// down doesn't ring late: it leaves a "Missed alarm" / "Timer done" notice.
//
// Alarms, the pomodoro lengths and when it last looked (seenAt) are kept in
// ~/.local/state/vesta/alarms.json.
Singleton {
    id: root

    readonly property string ringSound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
    readonly property string switchSound: "/usr/share/sounds/freedesktop/stereo/complete.oga"

    property var alarms: []
    property var pomodoro: C.DEFAULT_POMODORO
    // The last time due things were looked at: anything due after it that
    // nobody saw counts as missed.
    property real seenAt: 0

    // ── Countdown timer ── (ms; timerEnd 0 = not running; timerLeft = what
    // was left when paused)
    property real timerTotal: 0
    property real timerEnd: 0
    property real timerLeft: 0
    readonly property string timerState: timerEnd > 0 ? "running" : timerLeft > 0 ? "paused" : "idle"

    // ── Stopwatch ── (swStart 0 = stopped)
    property real swStart: 0
    property real swAccum: 0
    property var laps: []

    // ── Pomodoro ── (pomoPhase "" = off, else "work", "short" or "long")
    property string pomoPhase: ""
    property int pomoDone: 0
    property real pomoEnd: 0

    // How many Clock screens are up (two for a moment while pinning swaps
    // windows): while any are, `now` ticks for their numbers.
    property int tickers: 0
    readonly property bool ticking: tickers > 0
    property real now: Date.now()

    // What's ringing: [{ key, kind: "alarm" | "timer", label, snoozable }].
    property var ringing: []
    property var rings: []

    // ── Alarms ──

    // snoozeMin: how long a snooze lasts; snoozeLimit: -1 = the Settings
    // value, 0 = forever, -2 = no snoozing, else that many.
    function add(hour: int, minute: int, label: string, days: var, snoozeMin: int, snoozeLimit: int) {
        const id = Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
        setAlarms(alarms.concat([{ id: id, hour: hour, minute: minute, label: label, days: days, on: true, snoozeUntil: 0, snoozes: 0, snoozeMin: snoozeMin, snoozeLimit: snoozeLimit }]));
    }

    function update(id: string, change: var) {
        // A changed time or day starts afresh: no snooze left over.
        const fresh = "hour" in change || "minute" in change || "days" in change || change.on === false;
        setAlarms(alarms.map(a => a.id !== id ? a : Object.assign({}, a, change, fresh ? { snoozeUntil: 0, snoozes: 0 } : {})));
    }

    function remove(id: string) {
        const r = rings.find(x => x.alarmId === id);
        if (r)
            finish(r);
        setAlarms(alarms.filter(a => a.id !== id));
    }

    function setAlarms(list: var) {
        alarms = list;
        save();
        arm();
    }

    function maySnooze(a: var): bool {
        return C.canSnooze(a, C.limitFor(a, Settings.alarmSnoozeLimit));
    }

    function alarmById(id: string): var {
        return alarms.find(a => a.id === id) ?? null;
    }

    function timeText(hour: int, minute: int): string {
        return Qt.formatTime(new Date(2000, 0, 1, hour, minute), Settings.clock24h ? "HH:mm" : "h:mm AP");
    }

    // ── Timer ──

    function startTimer(ms: real) {
        if (ms <= 0)
            return;
        timerTotal = ms;
        timerLeft = 0;
        timerEnd = Date.now() + ms;
        arm();
    }

    function pauseTimer() {
        if (timerEnd <= 0)
            return;
        timerLeft = Math.max(1, timerEnd - Date.now());
        timerEnd = 0;
        arm();
    }

    function resumeTimer() {
        if (timerLeft <= 0)
            return;
        timerEnd = Date.now() + timerLeft;
        timerLeft = 0;
        arm();
    }

    function resetTimer() {
        timerEnd = 0;
        timerLeft = 0;
        timerTotal = 0;
        arm();
    }

    function timerRemaining(): real {
        return timerEnd > 0 ? Math.max(0, timerEnd - now) : timerLeft;
    }

    // ── Stopwatch ──

    function swElapsed(): real {
        return swAccum + (swStart > 0 ? Math.max(0, now - swStart) : 0);
    }

    function startStopwatch() {
        if (swStart === 0)
            swStart = Date.now();
        now = Date.now();
    }

    function pauseStopwatch() {
        if (swStart === 0)
            return;
        swAccum += Date.now() - swStart;
        swStart = 0;
        now = Date.now();
    }

    function lap() {
        if (swStart > 0) {
            now = Date.now();
            laps = [swElapsed()].concat(laps);
        }
    }

    function resetStopwatch() {
        swStart = 0;
        swAccum = 0;
        laps = [];
    }

    // ── Pomodoro ──

    function startPomodoro() {
        pomoPhase = "work";
        pomoDone = 0;
        pomoEnd = Date.now() + pomodoro.work * 60000;
        arm();
    }

    function skipPomodoro() {
        if (pomoPhase !== "")
            advancePomodoro();
    }

    function stopPomodoro() {
        pomoPhase = "";
        pomoDone = 0;
        pomoEnd = 0;
        arm();
    }

    function setPomodoro(change: var) {
        pomodoro = Object.assign({}, pomodoro, change);
        save();
    }

    function advancePomodoro() {
        const n = C.pomodoroNext(pomoPhase, pomoDone, pomodoro);
        pomoPhase = n.phase;
        pomoDone = n.done;
        pomoEnd = Date.now() + n.minutes * 60000;
        notify(n.phase === "work" ? "Back to work" : n.phase === "long" ? "Long break" : "Break time", n.minutes + " min");
        Quickshell.execDetached(["pw-play", switchSound]);
        arm();
    }

    // ── Looking for what's due ──

    // Aims the check at the next thing due (at most a minute away, so a
    // wake from suspend is noticed soon).
    function arm() {
        const t = Date.now();
        let next = t + 60000;
        for (const a of alarms) {
            const f = C.nextFire(a, t);
            if (f > 0)
                next = Math.min(next, f);
        }
        if (timerEnd > 0)
            next = Math.min(next, timerEnd);
        if (pomoEnd > 0)
            next = Math.min(next, pomoEnd);
        checker.interval = Math.max(200, Math.min(60000, next - t + 50));
        checker.restart();
    }

    function check() {
        const t = Date.now();
        let list = alarms, changed = false;
        for (const a of alarms) {
            const r = C.check(a, seenAt, t);
            if (r === null)
                continue;
            if (r.missed) {
                notify("Missed alarm", label(a));
                list = list.map(x => x.id === a.id ? C.afterRing(x) : x);
                changed = true;
            } else {
                ring("alarm", a.id, a.label !== "" ? a.label : "Alarm", timeText(a.hour, a.minute), maySnooze(a));
            }
        }
        if (timerEnd > 0 && t >= timerEnd) {
            const late = t - timerEnd > C.LATE_MS;
            const ended = timerEnd;
            timerEnd = 0;
            timerTotal = 0;
            if (late)
                notify("Timer done", "Ended at " + Qt.formatTime(new Date(ended), Settings.clock24h ? "HH:mm" : "h:mm AP"));
            else
                ring("timer", "", "Timer done", "", false);
        }
        if (pomoEnd > 0 && t >= pomoEnd)
            advancePomodoro();
        seenAt = t;
        if (changed)
            alarms = list;
        // Only what changes is saved: seenAt needs keeping only when
        // something was due (else nothing was missed behind it anyway).
        if (changed || ringing.length > 0)
            save();
        arm();
    }

    function label(a: var): string {
        return timeText(a.hour, a.minute) + (a.label !== "" ? " · " + a.label : "");
    }

    function notify(title: string, body: string) {
        Quickshell.execDetached(["notify-send", "-a", "Vesta", title, body]);
    }

    // ── Ringing ──

    function ring(kind: string, alarmId: string, title: string, body: string, snoozable: bool) {
        const key = kind === "alarm" ? "alarm:" + alarmId : "timer";
        if (rings.some(r => r.key === key))
            return;
        const r = ringComponent.createObject(root, { key: key, kind: kind, alarmId: alarmId, title: title, body: body, snoozable: snoozable });
        rings = rings.concat([r]);
        r.proc.running = true;
        publish();
    }

    function publish() {
        ringing = rings.map(r => ({ key: r.key, kind: r.kind, label: r.title, snoozable: r.snoozable }));
        if (rings.length > 0 && !sound.running)
            sound.running = true;
        else if (rings.length === 0)
            sound.running = false;
    }

    // Ends a ring: its notification goes (closing it also ends the waiting
    // notify-send), the sound stops if nothing else rings.
    function finish(r: var) {
        if (r.done)
            return;
        r.done = true;
        r.timeout.stop();
        if (r.proc.running) {
            if (r.notifId >= 0)
                Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
                    "--object-path", "/org/freedesktop/Notifications", "--method",
                    "org.freedesktop.Notifications.CloseNotification", String(r.notifId)]);
            else
                r.proc.running = false;
        }
        rings = rings.filter(x => x !== r);
        publish();
        r.destroy(1000);
    }

    function stop(key: string) {
        const r = rings.find(x => x.key === key);
        if (!r)
            return;
        finish(r);
        if (r.kind === "alarm")
            setAlarms(alarms.map(a => a.id === r.alarmId ? C.afterRing(a) : a));
    }

    function snooze(key: string) {
        const r = rings.find(x => x.key === key);
        const a = r ? alarmById(r.alarmId) : null;
        if (!a || !maySnooze(a))
            return stop(key);
        finish(r);
        setAlarms(alarms.map(x => x.id === a.id ? C.snoozed(x, Date.now()) : x));
    }

    // Nobody answered for a minute.
    function unanswered(r: var) {
        if (r.kind === "timer") {
            stop(r.key);
            notify("Timer done", "Ended at " + Qt.formatTime(new Date(), Settings.clock24h ? "HH:mm" : "h:mm AP"));
            return;
        }
        const a = alarmById(r.alarmId);
        if (a && maySnooze(a))
            return snooze(r.key);
        stop(r.key);
        if (a)
            notify("Missed alarm", label(a));
    }

    // The notification was answered (or closed without a choice: Stop).
    function answered(r: var, action: string) {
        if (r.done)
            return;
        if (action === "snooze")
            snooze(r.key);
        else
            stop(r.key);
    }

    Component {
        id: ringComponent

        QtObject {
            id: ring

            property string key
            property string kind
            property string alarmId
            property string title
            property string body
            property bool snoozable
            property int notifId: -1
            property bool done: false
            property string out: ""

            property Process proc: Process {
                command: ["notify-send", "-a", "Vesta", "-u", "critical", "-p", "-w", "-A", "stop=Stop"]
                    .concat(ring.snoozable ? ["-A", "snooze=Snooze"] : []).concat([ring.title, ring.body])
                stdout: SplitParser {
                    onRead: line => {
                        ring.out += line + "\n";
                        if (ring.notifId < 0 && /^\d+$/.test(line.trim()))
                            ring.notifId = Number(line.trim());
                    }
                }
                onExited: root.answered(ring, C.parseRing(ring.out).action)
            }
            property Timer timeout: Timer {
                interval: 60000
                running: true
                onTriggered: root.unanswered(ring)
            }
        }
    }

    // The ring sound, played again each time it ends while anything rings.
    property Process sound: Process {
        command: ["pw-play", root.ringSound]
        onExited: if (root.rings.length > 0) Qt.callLater(() => { if (root.rings.length > 0) root.sound.running = true; })
    }

    property Timer checker: Timer {
        onTriggered: root.check()
    }

    property Timer tick: Timer {
        interval: root.swStart > 0 ? 40 : 250
        repeat: true
        running: root.ticking
        onTriggered: root.now = Date.now()
    }

    // ── alarms.json ──

    property bool loaded: false

    function save() {
        if (!loaded)
            return;
        const text = JSON.stringify({ alarms: alarms, pomodoro: pomodoro, seenAt: seenAt }, null, 4) + "\n";
        if (text !== file.text())
            file.setText(text);
    }

    FileView {
        id: file
        path: Paths.stateDir + "/alarms.json"
        blockLoading: true
        printErrors: false
    }

    // Started once settings are read (the snooze limit and 12/24-hour
    // clock are in them): what came due while the shell was down is then
    // reported as missed.
    function begin() {
        if (loaded || !Settings.ready)
            return;
        const s = C.parseAlarms(file.text());
        alarms = s.alarms;
        pomodoro = s.pomodoro;
        seenAt = s.seenAt;
        loaded = true;
        check();
        save();
    }

    Connections {
        target: Settings
        function onReadyChanged() {
            root.begin();
        }
    }

    Component.onCompleted: begin()
}
