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

// The screen rect a frame covers, placed as SpriteFigure places it: by the
// hand (hx, hy), the feet or the top end (tx), mirrored about the anchor
// when facing left. Turning is ignored. `m` is the frame's metric.
function figureSpan(pose, m, pixel) {
    const by = pose.by ?? "hand";
    const ax = by === "feet" ? m.w / 2 : by === "top" ? (m.tx ?? m.w / 2) : (m.hx ?? 0);
    const ay = by === "feet" ? m.h : by === "top" ? 0 : (m.hy ?? 0);
    const left = (pose.face ?? 1) < 0 ? m.w - ax : ax;
    return { x: pose.x - left * pixel, y: pose.y - ay * pixel, w: m.w * pixel, h: m.h * pixel };
}

// How far `span` reaches into `rect` from its left or right edge (0 when
// they don't overlap, or it sits inside without touching an edge).
function edgeCover(rect, span) {
    const none = { left: 0, right: 0 };
    if (!rect || !span)
        return none;
    const l = Math.max(rect.x, span.x), r = Math.min(rect.x + rect.w, span.x + span.w);
    const t = Math.max(rect.y, span.y), b = Math.min(rect.y + rect.h, span.y + span.h);
    if (r <= l || b <= t)
        return none;
    if (span.x <= rect.x)
        return { left: r - rect.x, right: 0 };
    if (span.x + span.w >= rect.x + rect.w)
        return { left: 0, right: rect.x + rect.w - l };
    return none;
}

// Steps a list of moves (SpriteMove) to time t. `state` ({ i, mt0, end,
// start }: the current move, when it started and ends, the pose it started
// from) is updated as moves finish; each one hands its end pose to the next.
// `ctxAt(mt0, start)` builds the context a move is asked with. Returns the
// pose at t (null once the last move ended), whether it's done, and the
// moves that ended in this step, in order.
function advance(moves, state, t, ctxAt) {
    const ended = [];
    while (t >= state.end) {
        const m = moves[state.i];
        const endPose = m.pose(ctxAt(state.mt0, state.start), state.end) ?? state.start;
        ended.push(m);
        state.i++;
        if (state.i >= moves.length)
            return { pose: null, done: true, ended: ended };
        state.start = endPose;
        state.mt0 = state.end;
        state.end = moves[state.i].end(ctxAt(state.mt0, state.start));
    }
    return { pose: moves[state.i].pose(ctxAt(state.mt0, state.start), t), done: false, ended: ended };
}
