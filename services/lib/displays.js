.pragma library

// Pure helpers for the Displays page and service (tests/tst_displays.qml).
// Positions and sizes are in logical pixels, what Hyprland's monitor
// positions use: a 1920 px wide monitor at scale 1.5 is 1280 wide.

// "1920x1080@144.00Hz" (an availableModes entry) → "1920x1080@144.00", the
// form overrides.monitorState gives, so the two compare equal. null if it
// isn't a mode.
function normalMode(s) {
    const m = /^(\d+)x(\d+)@(\d+(?:\.\d+)?)(?:Hz)?$/.exec(String(s).trim());
    if (!m)
        return null;
    return m[1] + "x" + m[2] + "@" + Number(m[3]).toFixed(2);
}

// What Keep saves: the live state if it is the change asked for (on or off
// alike, and when on the same mode and nearly the same scale; Hyprland may
// round a scale or move a monitor), else the value asked for, since
// something undid the preview and Keep applies it again.
function keptValue(live, value) {
    if (live === null || live === undefined || live.enabled !== value.enabled)
        return value;
    if (!value.enabled)
        return live;
    return live.mode === value.mode && Math.abs(live.scale - value.scale) < 0.1 ? live : value;
}

// "1920x1080@144.00" → "1920 × 1080, 144 Hz" ("60.02 Hz" keeps its decimals).
function modeLabel(mode) {
    const m = /^(\d+)x(\d+)@(\d+(?:\.\d+)?)$/.exec(String(mode));
    if (!m)
        return String(mode);
    const r = Number(m[3]);
    const hz = Math.abs(r - Math.round(r)) < 0.005 ? String(Math.round(r)) : r.toFixed(2);
    return m[1] + " × " + m[2] + ", " + hz + " Hz";
}

// 1.25 → "125 %".
function scaleLabel(scale) {
    return Math.round(Number(scale) * 100) + " %";
}

// A monitor's size in logical pixels; transforms 1, 3, 5 and 7 turn it
// on its side.
function logicalSize(width, height, scale, transform) {
    const s = Number(scale) > 0 ? Number(scale) : 1;
    const turned = (transform ?? 0) % 2 === 1;
    const w = Math.round((turned ? height : width) / s);
    const h = Math.round((turned ? width : height) / s);
    return { w: w, h: h };
}

// "XxY" (may be negative) → { x, y }; null if it isn't one.
function parsePosition(p) {
    const m = /^(-?\d+)x(-?\d+)$/.exec(String(p));
    return m ? { x: Number(m[1]), y: Number(m[2]) } : null;
}

// The smallest box holding every rect { x, y, w, h }.
function bounds(rects) {
    if (rects.length === 0)
        return { x: 0, y: 0, w: 0, h: 0 };
    const x = Math.min(...rects.map(r => r.x));
    const y = Math.min(...rects.map(r => r.y));
    const right = Math.max(...rects.map(r => r.x + r.w));
    const bottom = Math.max(...rects.map(r => r.y + r.h));
    return { x: x, y: y, w: right - x, h: bottom - y };
}

// Where a monitor being turned on goes: right of everything that's on.
function rightOf(rects) {
    if (rects.length === 0)
        return { x: 0, y: 0 };
    const b = bounds(rects);
    return { x: b.x + b.w, y: b.y };
}

function overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

// Along one axis: slide v so the two still share some edge, then pull it
// into line with o's start or end when within `threshold`.
function alongEdge(v, len, oStart, oLen, threshold) {
    let p = clamp(v, oStart - len + 1, oStart + oLen - 1);
    const ends = [oStart, oStart + oLen - len];
    for (const e of ends)
        if (Math.abs(p - e) <= threshold)
            return e;
    return p;
}

// A dropped monitor `r` { x, y, w, h } snaps against `others`: to the
// nearest spot touching one of their edges (left, right, above or below,
// sharing some of that edge) and overlapping none of them. Returns { x, y },
// or null when there is no such spot. With no others it stays where it is.
function snap(r, others, threshold) {
    const t = threshold ?? 0;
    if (others.length === 0)
        return { x: Math.round(r.x), y: Math.round(r.y) };
    const candidates = [];
    for (const o of others) {
        const y = alongEdge(r.y, r.h, o.y, o.h, t);
        const x = alongEdge(r.x, r.w, o.x, o.w, t);
        candidates.push({ x: o.x - r.w, y: y }, { x: o.x + o.w, y: y }, { x: x, y: o.y - r.h }, { x: x, y: o.y + o.h });
    }
    let best = null;
    let bestDist = Infinity;
    for (const c of candidates) {
        const placed = { x: Math.round(c.x), y: Math.round(c.y), w: r.w, h: r.h };
        if (others.some(o => overlaps(placed, o)))
            continue;
        const d = (placed.x - r.x) ** 2 + (placed.y - r.y) ** 2;
        if (d < bestDist) {
            bestDist = d;
            best = { x: placed.x, y: placed.y };
        }
    }
    return best;
}
