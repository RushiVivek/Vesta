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
