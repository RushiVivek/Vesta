.pragma library

// The skyline overview's geometry (window px). One building per workspace,
// left to right; its live picture is a screen of sw x sh on the face.
//
// A building's shape is keyed by its workspace number, not drawn at random,
// so workspace 2 is the same building every time the view opens. Inserting
// a workspace renumbers the ones after it, so their buildings snap to their
// new numbers' shapes.

// The screen's width, as a share of the window's: four buildings across.
const SW = 0.19;

// 0..1, fixed per (id, salt).
// Mixed (murmur's finaliser) so neighbouring ids and salts don't line up.
function frac(id, salt) {
    let h = Math.imul(id * 64 + salt, 2654435761);
    h = Math.imul(h ^ (h >>> 16), 0x85ebca6b);
    h = Math.imul(h ^ (h >>> 13), 0xc2b2ae35);
    return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}

// Width, height, and the screen's top below the roof, for a sw x sh screen.
// The heights are fractions of the monitor height H = sh / SW.
function building(id, sw, sh) {
    const H = sh / SW;
    const w = sw * (1.08 + 0.14 * frac(id, 1));
    const h = H * (0.45 + 0.35 * frac(id, 2));
    const lo = sh * 0.1, hi = h - sh - H * 0.17;
    return { w: w, h: h, screenY: lo + (hi - lo) * frac(id, 3) };
}

// The half-built spare: shorter than any finished building.
function halfBuilt(id, sw, sh) {
    const H = sh / SW;
    return { w: sw * 1.08, h: H * 0.3, screenY: sh * 0.1 };
}

// ids in order (extraId is the half-built spare among them), selected is an
// index into ids. A row narrower than the window is centred; a wider one
// slides to centre the selection, never leaving a gap at either end.
function layout(ids, extraId, W, H, selected) {
    // Four buildings fit across; more slide.
    const sw = W * SW, sh = sw * H / W, pitch = sw * 1.3, ground = H * 0.92;
    const row = ids.length * pitch;
    let offset;
    if (row <= W)
        offset = (W - row) / 2;
    else
        offset = Math.max(W - row, Math.min(0, W / 2 - (selected + 0.5) * pitch));
    const items = ids.map((id, i) => {
        const half = id === extraId;
        const b = half ? halfBuilt(id, sw, sh) : building(id, sw, sh);
        const cx = offset + (i + 0.5) * pitch, x = cx - b.w / 2, y = ground - b.h;
        return { id: id, x: x, y: y, w: b.w, h: b.h, sx: cx - sw / 2, sy: y + b.screenY, half: half };
    });
    return { sw: sw, sh: sh, pitch: pitch, offset: offset, ground: ground, items: items };
}

// The workspace whose building is under (x, y), or 0.
function hit(L, x, y) {
    for (const it of L.items)
        if (x >= it.x && x <= it.x + it.w && y >= it.y && y <= it.y + it.h)
            return it.id;
    return 0;
}

// Between buildings i and i+1, above the ground: the number a workspace
// inserted there gets (ids[i] + 1). Anywhere else 0.
function gapAt(L, x, y) {
    if (y >= L.ground)
        return 0;
    const a = L.items;
    for (let i = 0; i + 1 < a.length; i++)
        if (x > a[i].x + a[i].w && x < a[i + 1].x)
            return a[i].id + 1;
    return 0;
}

// The web for a swing along the street from x0 to x1: the roof corner
// strictly between them nearest the middle (the higher one on a tie).
function anchorFor(L, x0, x1) {
    const lo = Math.min(x0, x1), hi = Math.max(x0, x1), mid = (lo + hi) / 2;
    let best = null;
    for (const it of L.items)
        for (const x of [it.x, it.x + it.w]) {
            if (x <= lo || x >= hi)
                continue;
            const d = Math.abs(x - mid);
            if (!best || d < best.d - 1e-6 || (Math.abs(d - best.d) <= 1e-6 && it.y < best.y))
                best = { x: x, y: it.y, d: d };
        }
    if (best)
        return { x: best.x, y: best.y };
    const top = Math.min(...L.items.map(it => it.y));
    return { x: mid, y: isFinite(top) ? top : 0 };
}

// His hand swinging from a to b on a web from `anchor`, t: 0 -> 1. The
// angle round the anchor goes from a's to b's, and he reels in (up to 30 %
// at the middle) so he rises off the street rather than scraping it.
// angle: the web's angle from straight down.
function swing(a, b, anchor, t) {
    const e = 0.5 - 0.5 * Math.cos(Math.PI * t);
    const pa = Math.atan2(a.x - anchor.x, a.y - anchor.y), pb = Math.atan2(b.x - anchor.x, b.y - anchor.y);
    const ra = Math.hypot(a.x - anchor.x, a.y - anchor.y), rb = Math.hypot(b.x - anchor.x, b.y - anchor.y);
    const phi = pa + (pb - pa) * e;
    const r = (ra + (rb - ra) * e) * (1 - 0.3 * Math.sin(Math.PI * t));
    return { x: anchor.x + r * Math.sin(phi), y: anchor.y + r * Math.cos(phi), angle: phi };
}

// A whole hop along the street, his hand from a to b, t: 0 -> 1. From the
// street (`jump`) he first jumps `rise` px straight up, drifting a little
// toward b (the first 30 %), fires the web at the top and swings on it
// (K.swing from there to b), landing for the last part. From mid-air he
// swings at once. phase: "jump", "swing" or "land".
function leap(a, b, anchor, rise, jump, t) {
    const J = jump ? 0.3 : 0;
    const apex = jump ? { x: a.x + (b.x - a.x) * 0.12, y: a.y - rise } : a;
    if (t < J) {
        const u = t / J, up = 1 - (1 - u) * (1 - u);
        return { x: a.x + (apex.x - a.x) * u, y: a.y + (apex.y - a.y) * up, angle: 0, phase: "jump" };
    }
    const v = J < 1 ? (t - J) / (1 - J) : 1;
    const p = swing(apex, b, anchor, v);
    return { x: p.x, y: p.y, angle: p.angle, phase: v > 0.85 ? "land" : "swing" };
}
