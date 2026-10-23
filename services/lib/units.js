.pragma library

// Battery level and wifi strength arrive as 0..1 or 0..100 depending on the
// Quickshell version, and can be missing while a device appears or vanishes.
// Values up to 1 are fractions (so 1 means full, not 1 %).
function toPercent(value) {
    const n = Number(value);
    if (!isFinite(n) || n <= 0)
        return 0;
    return Math.round(n <= 1 ? n * 100 : Math.min(n, 100));
}

// Battery time left as "3 h 10 m" / "25 m"; "" when there's no estimate
// (UPower reports 0 while it's still working one out).
function duration(seconds) {
    const minutes = Math.floor(Number(seconds) / 60);
    if (!isFinite(minutes) || minutes < 1)
        return "";
    const h = Math.floor(minutes / 60);
    const m = minutes % 60;
    return h > 0 ? h + " h " + m + " m" : m + " m";
}
