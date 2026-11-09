.pragma library

// Spider-Man's swing maths, for the moves in ../moves/ (screen px, dir ±1).

// Running in along the ground, u: 0 -> 1. He starts a third of the screen
// back from the middle and stops just short of it, toward the side he's going.
function runX(dir, w, u) {
    return w / 2 - dir * w * 0.32 + dir * w * 0.28 * u;
}

// Where the pendulum starts: his hand's distance from the anchor and its
// angle from straight down (negative = left of the anchor).
function pendulumStart(hand, anchor) {
    const dx = hand.x - anchor.x, dy = hand.y - anchor.y;
    return { r: Math.hypot(dx, dy), phi: Math.atan2(dx, dy) };
}

function ease(v) {
    return v < 0.5 ? 2 * v * v : 1 - Math.pow(-2 * v + 2, 2) / 2;
}

// His hand at swing progress v (0 -> 1) under a moving anchor: from where he
// started round to the other side (0.7 of the way back up), reeling in to
// 65 % so the arc rises; never lower than `lowest` (his feet would leave the
// screen). angle: the line's angle from straight down.
function pendulum(start, anchor, v, lowest) {
    const e = ease(Math.max(0, Math.min(1, v)));
    const phi = start.phi + (-0.7 * start.phi - start.phi) * e;
    const r = start.r * (1 - 0.35 * e);
    return {
        x: anchor.x + r * Math.sin(phi),
        y: Math.min(anchor.y + r * Math.cos(phi), lowest),
        angle: phi
    };
}

// Flying after letting go at `rel`, landing his hand at (landX, handAtLand)
// after T seconds; dt seconds in. g: gravity in px/s².
function flight(rel, landX, handAtLand, T, dt, g) {
    const vx = (landX - rel.x) / T;
    const vy = (handAtLand - rel.y - 0.5 * g * T * T) / T;
    return { x: rel.x + vx * dt, y: rel.y + vy * dt + 0.5 * g * dt * dt };
}

// How far below the hand a frame reaches once mirrored (face -1) and turned
// by `angle` (radians, clockwise, as drawn): the lowest of its corners, in
// sprite px. A turned frame's body sticks out sideways, so it can reach
// lower than its own height.
function hangDepth(m, angle, face) {
    const s = Math.sin(angle), c = Math.cos(angle);
    let low = -Infinity;
    for (const dx of [-m.hx, m.w - m.hx])
        for (const dy of [-m.hy, m.h - m.hy])
            low = Math.max(low, face * dx * s + dy * c);
    return low;
}

// The hand and the frame's turn while swinging, with the whole drawn frame
// (`m` at `scale`, turned when `rotate`) kept above `ground`.
function swingPose(start, anchor, v, ground, m, rotate, face, scale) {
    const p = pendulum(start, anchor, v, Infinity);
    const angle = rotate ? -p.angle * 0.8 : 0;
    return { x: p.x, y: Math.min(p.y, ground - hangDepth(m, angle, face) * scale), angle: angle };
}

// Where the web pulling a moved window hooks it: the point at mid-height
// nearest to `from` (him). `win` is the window in its workspace ({ x, y, w,
// h }, monitor px; `old` while Hyprland still has it on the workspace being
// left); workspaces sit either side of the seam, the new one on the side
// he's going. null without a window.
function tetherPoint(win, seam, dir, w, from) {
    if (!win)
        return null;
    const newLeft = dir > 0 ? seam : seam - w;
    const left = (win.old ? (dir > 0 ? seam - w : seam) : newLeft) + win.x;
    return { x: Math.max(left, Math.min(left + win.w, from.x)), y: win.y + win.h / 2 };
}

// His other hand, holding the web that pulls the window.
function otherHand(hand, dir, scale) {
    return { x: hand.x - dir * 12 * scale, y: hand.y + 18 * scale };
}
