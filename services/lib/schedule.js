.pragma library

// Daily time windows for do-not-disturb and night light
// (tests/tst_schedule.qml). Times are "HH:MM" strings.

// Minutes since midnight, or -1 when the text isn't a time.
function minutes(text) {
    const m = /^(\d{2}):(\d{2})$/.exec(String(text));
    if (!m)
        return -1;
    const h = Number(m[1]), min = Number(m[2]);
    return h < 24 && min < 60 ? h * 60 + min : -1;
}

// Is `nowMin` in [from, to)? A window may wrap past midnight; an empty or
// malformed one is never on.
function inWindow(from, to, nowMin) {
    const a = minutes(from), b = minutes(to);
    if (a < 0 || b < 0 || a === b)
        return false;
    return a < b ? nowMin >= a && nowMin < b : nowMin >= a || nowMin < b;
}

// One look at the wall clock. Schedules poll this every so often rather
// than sleeping until the next boundary: a timer doesn't count time spent
// suspended, so it would wake hours late. `last` is what the previous look
// saw (null: none yet, or the schedule just changed). Returns { last, set }:
// `set` is the state to apply when the window flipped since then, else null,
// so a manual toggle holds until the next flip.
function poll(last, from, to, date) {
    const now = inWindow(from, to, date.getHours() * 60 + date.getMinutes());
    return { last: now, set: now !== last ? now : null };
}
