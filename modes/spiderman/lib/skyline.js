.pragma library

// The skyline overview's geometry (window px). One building per workspace,
// left to right; its live picture is a screen of sw x sh on the face.
//
// A building's shape is keyed by its workspace number, not drawn at random,
// so workspace 2 is the same building every time the view opens. Inserting
// a workspace renumbers the ones after it, so their buildings snap to their
// new numbers' shapes.

// 0..1, fixed per (id, salt).
// Mixed (murmur's finaliser) so neighbouring ids and salts don't line up.
function frac(id, salt) {
    let h = Math.imul(id * 64 + salt, 2654435761);
    h = Math.imul(h ^ (h >>> 16), 0x85ebca6b);
    h = Math.imul(h ^ (h >>> 13), 0xc2b2ae35);
    return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}

// Width, height, and the screen's top below the roof, for a sw x sh screen.
// The heights are fractions of the monitor height H = sh / 0.15.
function building(id, sw, sh) {
    const H = sh / 0.15;
    const w = sw * (1.08 + 0.14 * frac(id, 1));
    const h = H * (0.45 + 0.35 * frac(id, 2));
    const lo = sh * 0.1, hi = h - sh - H * 0.1;
    return { w: w, h: h, screenY: lo + (hi - lo) * frac(id, 3) };
}

// The half-built spare: shorter than any finished building.
function halfBuilt(id, sw, sh) {
    const H = sh / 0.15;
    return { w: sw * 1.08, h: H * 0.3, screenY: sh * 0.1 };
}

// ids in order (extraId is the half-built spare among them), selected is an
// index into ids. A row narrower than the window is centred; a wider one
// slides to centre the selection, never leaving a gap at either end.
function layout(ids, extraId, W, H, selected) {
    // Five buildings fit across (the usual 3-5 workspaces); more slide.
    const sw = W * 0.15, sh = sw * H / W, pitch = sw * 1.3, ground = H * 0.92;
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

// Spidey's hop from roof point a to roof point b, t: 0 -> 1. A pendulum-like
// dip below the straight line (0.35 of the distance at the middle), and the
// tilt of a body swinging under a web anchored above the middle: leaning
// back on the way down, forward on the way up.
function arc(a, b, t) {
    const dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy);
    const dir = dx >= 0 ? 1 : -1;
    return {
        x: a.x + dx * t,
        y: a.y + dy * t + 0.35 * d * Math.sin(Math.PI * t),
        angle: dir * (t - 0.5) * 1.2
    };
}
