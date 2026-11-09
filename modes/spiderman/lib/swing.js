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
