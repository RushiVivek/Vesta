.pragma library

// The Clock app's rules: when an alarm rings next, whether a ring was
// missed, snoozing, the pomodoro cycle, and how times read. Times are
// wall-clock milliseconds (Date.now()), never counted timer ticks, so a
// suspend or a slow tick can't make an alarm drift.
//
// An alarm is { id, hour, minute, label, days, on, snoozeUntil, snoozes }:
// days are 0 = Sunday … 6 = Saturday, [] = once; snoozeUntil is when a
// snoozed ring comes back (0 = none); snoozes counts this ring's snoozes;
// snoozeMin is how long a snooze lasts; snoozeLimit how many it may have
// (-1 = the Settings value, 0 = forever, -2 = no snoozing).

var DEFAULT_POMODORO = { work: 25, short: 5, long: 15, every: 4 };

// A ring more than this late counts as missed: it doesn't ring.
var LATE_MS = 60000;

function isInt(v, lo, hi) {
    return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi;
}

// alarms.json. Bad alarms are dropped; anything missing gets its default.
function parseAlarms(text) {
    let o = null;
    try {
        o = JSON.parse(text);
    } catch (e) {}
    const ok = o !== null && typeof o === "object";
    const alarms = [];
    for (const a of ok && Array.isArray(o.alarms) ? o.alarms : []) {
        if (a === null || typeof a !== "object" || typeof a.id !== "string" || !isInt(a.hour, 0, 23) || !isInt(a.minute, 0, 59))
            continue;
        alarms.push({
            id: a.id,
            hour: a.hour,
            minute: a.minute,
            days: Array.isArray(a.days) ? a.days.filter(d => isInt(d, 0, 6)) : [],
            on: a.on !== false,
            label: typeof a.label === "string" ? a.label : "",
            snoozeUntil: typeof a.snoozeUntil === "number" ? a.snoozeUntil : 0,
            snoozes: isInt(a.snoozes, 0, 1000) ? a.snoozes : 0,
            snoozeMin: isInt(a.snoozeMin, 1, 60) ? a.snoozeMin : 5,
            snoozeLimit: isInt(a.snoozeLimit, -2, 99) ? a.snoozeLimit : -1
        });
    }
    const p = ok && o.pomodoro !== null && typeof o.pomodoro === "object" ? o.pomodoro : {};
    const pomodoro = {};
    for (const k in DEFAULT_POMODORO)
        pomodoro[k] = isInt(p[k], 1, 600) ? p[k] : DEFAULT_POMODORO[k];
    return { alarms: alarms, pomodoro: pomodoro, seenAt: ok && typeof o.seenAt === "number" ? o.seenAt : 0 };
}

// The first time strictly after `afterMs` the alarm rings: a pending snooze,
// or its time on one of its days. -1 when it's off.
function nextFire(alarm, afterMs) {
    if (!alarm.on)
        return -1;
    const from = new Date(afterMs);
    let t = -1;
    for (let i = 0; i <= 7 && t < 0; i++) {
        const c = new Date(from.getFullYear(), from.getMonth(), from.getDate() + i, alarm.hour, alarm.minute);
        if (c.getTime() > afterMs && (alarm.days.length === 0 || alarm.days.indexOf(c.getDay()) !== -1))
            t = c.getTime();
    }
    if (alarm.snoozeUntil > afterMs && (t < 0 || alarm.snoozeUntil < t))
        t = alarm.snoozeUntil;
    return t;
}

// Whether the alarm came due between two checks: { at, missed } (missed =
// more than a minute late, e.g. asleep through it), or null. A first check
// (fromMs 0) has nothing behind it.
function check(alarm, fromMs, toMs) {
    if (fromMs <= 0)
        return null;
    const t = nextFire(alarm, fromMs);
    if (t < 0 || t > toMs)
        return null;
    return { at: t, missed: toMs - t > LATE_MS };
}

// Done ringing (stopped, missed, or out of snoozes): a once-only alarm turns
// itself off.
function afterRing(alarm) {
    return Object.assign({}, alarm, { snoozeUntil: 0, snoozes: 0, on: alarm.on && alarm.days.length > 0 });
}

function snoozed(alarm, nowMs) {
    return Object.assign({}, alarm, { snoozeUntil: nowMs + (alarm.snoozeMin || 5) * 60000, snoozes: alarm.snoozes + 1 });
}

// How many snoozes an alarm gets: its own limit, or the Settings value.
// 0 = forever, -1 = none.
function limitFor(alarm, settingLimit) {
    const l = alarm.snoozeLimit ?? -1;
    return l === -1 ? settingLimit : l === -2 ? -1 : l;
}

function canSnooze(alarm, limit) {
    return limit === 0 || (limit > 0 && alarm.snoozes < limit);
}

var DAY_NAMES = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

function daysLabel(days) {
    const set = DAY_NAMES.map((_, i) => days.indexOf(i) !== -1);
    const n = set.filter(x => x).length;
    if (n === 0)
        return "Once";
    if (n === 7)
        return "Every day";
    if (n === 5 && !set[0] && !set[6])
        return "Weekdays";
    if (n === 2 && set[0] && set[6])
        return "Weekends";
    return [1, 2, 3, 4, 5, 6, 0].filter(i => set[i]).map(i => DAY_NAMES[i]).join(", ");
}

// What comes after a pomodoro phase; `done` counts finished work blocks.
function pomodoroNext(phase, done, p) {
    if (phase !== "work")
        return { phase: "work", done: done, minutes: p.work };
    const d = done + 1;
    return d % p.every === 0 ? { phase: "long", done: d, minutes: p.long } : { phase: "short", done: d, minutes: p.short };
}

function pad(n) {
    return n < 10 ? "0" + n : String(n);
}

// "m:ss.cc", or "h:mm:ss.cc" from an hour.
function stopwatch(ms) {
    const cs = Math.floor(Math.max(0, ms) / 10);
    const h = Math.floor(cs / 360000), m = Math.floor(cs / 6000) % 60, s = Math.floor(cs / 100) % 60;
    const tail = pad(s) + "." + pad(cs % 100);
    return h > 0 ? h + ":" + pad(m) + ":" + tail : m + ":" + tail;
}

// What `notify-send -p -w` printed: the notification's id, then the action
// picked. Anything but Snooze (Stop, or closed without a choice) stops.
function parseRing(stdout) {
    const lines = stdout.split("\n").map(l => l.trim()).filter(l => l !== "");
    const id = lines.length > 0 && /^\d+$/.test(lines[0]) ? Number(lines[0]) : -1;
    return { id: id, action: lines.slice(1).indexOf("snooze") !== -1 ? "snooze" : "stop" };
}

// A typed time of day → minutes after midnight, or -1: "9", "9:30",
// "0930", "21:05", "7.45", with an optional am / pm.
function parseClock(text) {
    const m = /^(\d{1,2})(?:[:.]?(\d{2}))?\s*([ap])?\.?m?\.?$/i.exec(String(text).trim());
    if (!m)
        return -1;
    let h = Number(m[1]);
    const min = m[2] === undefined ? 0 : Number(m[2]);
    if (min > 59)
        return -1;
    if (m[3]) {
        if (h < 1 || h > 12)
            return -1;
        h = h % 12 + (m[3].toLowerCase() === "p" ? 12 : 0);
    } else if (h > 23) {
        return -1;
    }
    return h * 60 + min;
}
