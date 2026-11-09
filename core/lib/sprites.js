.pragma library

// Rules for the sprite engine (core/Sprite*.qml): figures drawn from frames
// a mode's build step put under the data folder (see docs/core.md).

// The pack and skin to draw: the ones the settings name when the index
// lists them, else the first pack / that pack's first skin. null when there
// is nothing to draw.
function pickFigure(index, figure, skin) {
    const packs = index && Array.isArray(index.packs) ? index.packs : [];
    const pack = packs.find(p => p.id === figure) || packs[0];
    if (!pack || !Array.isArray(pack.skins) || pack.skins.length === 0)
        return null;
    const s = pack.skins.find(k => k.id === skin) || pack.skins[0];
    return { pack: pack.id, skin: s.id };
}

// A cubic bezier easing ([x1, y1, x2, y2], as Hyprland's curves): the
// progress at time fraction x.
function bezier(c, x) {
    if (x <= 0)
        return 0;
    if (x >= 1)
        return 1;
    const cx = 3 * c[0], bx = 3 * (c[2] - c[0]) - cx, ax = 1 - cx - bx;
    const cy = 3 * c[1], by = 3 * (c[3] - c[1]) - cy, ay = 1 - cy - by;
    let lo = 0, hi = 1;
    for (let i = 0; i < 30; i++) {
        const m = (lo + hi) / 2;
        if (((ax * m + bx) * m + cx) * m < x)
            lo = m;
        else
            hi = m;
    }
    const t = (lo + hi) / 2;
    return ((ay * t + by) * t + cy) * t;
}

// Where the incoming workspace's edge is on screen. Workspaces sit side by
// side, k at x = (k - cam) * w; `cam` slides from where it was toward
// `target` (+1 per step right). Going right it's the target's left edge,
// going left its right edge.
function seamX(dir, target, cam, w) {
    return (target - cam + (dir > 0 ? 0 : 1)) * w;
}

// The frame for `progress` (0..1) through a list.
function frameAt(names, progress) {
    if (!names || names.length === 0)
        return "";
    const i = Math.floor(progress * names.length);
    return names[Math.max(0, Math.min(names.length - 1, i))];
}

// Screen pixels per sprite pixel: standing about 130 px tall at size 1 on a
// 1080 px screen, in quarter steps so pixel art stays even.
function scaleFor(standH, size, h) {
    return Math.max(0.5, Math.round(130 * size * (h / 1080) / standH * 4) / 4);
}
