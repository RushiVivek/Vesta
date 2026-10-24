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

// Milliseconds until the window next starts or ends: at least a second, so a
// timer set from it never spins.
function msToNextBoundary(from, to, date) {
    const a = minutes(from), b = minutes(to);
    const now = date.getHours() * 3600000 + date.getMinutes() * 60000 + date.getSeconds() * 1000 + date.getMilliseconds();
    let best = 24 * 3600000;
    for (const t of [a, b]) {
        if (t < 0)
            continue;
        let d = t * 60000 - now;
        if (d <= 0)
            d += 24 * 3600000;
        best = Math.min(best, d);
    }
    return Math.max(best, 1000);
}
