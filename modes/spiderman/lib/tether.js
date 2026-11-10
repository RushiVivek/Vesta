.pragma library

// Spider-Man's webs for panels and popups (modes/spiderman/hang/): pure
// motion, so the moves stay short and it can be tested on its own.

// 0 -> 1 with one springy overshoot (about 1.12, two thirds of the way),
// then settling exactly on 1: a panel landing on the end of a web.
function bounce(p) {
    if (p <= 0)
        return 0;
    if (p >= 1)
        return 1;
    return 1 - Math.cos(1.5 * Math.PI * p) * Math.exp(-3.2 * p);
}

// Webs always hang from the top of the screen, straight above the panel's
// middle (even when the bar or the panel is at the bottom).
function strandTop(rest) {
    return { x: rest.x + rest.w / 2, y: 0 };
}

// Where the web meets the panel: the middle of its top edge, as moved.
function strandEnd(rest, target) {
    return { x: rest.x + rest.w / 2 + (target?.dx ?? 0), y: rest.y + (target?.dy ?? 0) };
}

// How far up a panel goes to be out of sight above the screen.
function hiddenDy(rest) {
    return -(rest.y + rest.h + 20);
}

// The panel's offset a move starts from: where the last one left it, or
// `fallback` (out of sight, for a fresh entrance).
function startDy(start, fallback) {
    return start?.target?.dy ?? fallback;
}

function ease(p) {
    return Math.max(0, Math.min(1, p));
}

// The angle (radians, Qt's: positive turns clockwise) at which a w×h panel
// hung by one top corner rests, its middle straight below that corner. Hung
// by the right corner it turns anticlockwise: the free left side drops.
function hangAngle(w, h, pivot) {
    const a = Math.atan(h / w) - Math.PI / 2;
    return pivot === "left" ? -a : a;
}

// A panel whose other web snapped (p: 0..1 through it): it swings down on
// one corner past hanging straight (by about 7°), settles back, then lets go
// and falls `fall` px. Returns { angle, dy }.
function swingOff(p, w, h, pivot, fall) {
    const hang = hangAngle(w, h, pivot);
    const over = hang + Math.sign(hang) * 0.12;
    const wave = q => (1 - Math.cos(Math.PI * q)) / 2;
    if (p >= 1)
        return { angle: hang, dy: fall };
    if (p < 0.55)
        return { angle: over * wave(Math.max(0, p) / 0.55), dy: 0 };
    if (p < 0.68)
        return { angle: over + (hang - over) * wave((p - 0.55) / 0.13), dy: 0 };
    const q = Math.min(1, (p - 0.68) / 0.32);
    return { angle: hang, dy: fall * q * q };
}

// A clicked bubble (p: 0..1 through it; side: -1 or 1 toward the screen
// centre). Until 0.35 its web stretches as it's pulled toward the centre
// (`stretch` 0..1); then the web snaps and it flies off its own edge of the
// screen, `dist` px, rising and turning (`stretch` -1).
function flick(p, side, dist) {
    if (p < 0.35) {
        const e = Math.max(0, p) / 0.35;
        const k = Math.sin(e * Math.PI / 2);
        return { dx: side * 24 * k, dy: 18 * k, angle: side * 0.06 * k, stretch: e };
    }
    const q = p >= 1 ? 1 : (p - 0.35) / 0.65;
    return {
        dx: side * 24 - side * (dist + 24) * Math.pow(q, 1.6),
        dy: 18 - 260 * q,
        angle: side * 0.06 - side * 0.7 * q,
        stretch: -1
    };
}

// The panel's offset a move starts from (see SpriteChoreography): where the
// last move left it, or out of sight `hidden` px up for a fresh entrance.
function startTarget(start, hidden) {
    const t = start?.target;
    return t ? { dx: t.dx ?? 0, dy: t.dy ?? 0, angle: t.angle ?? 0, px: t.px ?? 0, py: t.py ?? 0 }
        : { dx: 0, dy: hidden, angle: 0, px: 0, py: 0 };
}

// Where a point of the panel (lx, ly in its own px) is on screen, moved and
// turned as `target` says.
function turnPoint(rest, target, lx, ly) {
    const a = target?.angle ?? 0, px = target?.px ?? 0, py = target?.py ?? 0;
    const x = lx - px, y = ly - py;
    return {
        x: rest.x + (target?.dx ?? 0) + px + x * Math.cos(a) - y * Math.sin(a),
        y: rest.y + (target?.dy ?? 0) + py + x * Math.sin(a) + y * Math.cos(a)
    };
}

// A panel's corner hanging on a web from `anchor` (p: 0..1 through the
// swing-off): it swings from where it was (phi0, radians from straight
// down, + toward +x) past straight below the anchor and back, in step with
// swingOff's turn. Returns the corner's position.
function pendulum(p, anchor, len, phi0) {
    const wave = q => (1 - Math.cos(Math.PI * q)) / 2;
    const over = -phi0 * 0.15;
    let phi = 0;
    if (p < 0.55)
        phi = phi0 + (over - phi0) * wave(Math.max(0, p) / 0.55);
    else if (p < 0.68)
        phi = over * (1 - wave((p - 0.55) / 0.13));
    return { x: anchor.x + len * Math.sin(phi), y: anchor.y + len * Math.cos(phi) };
}

// A cut web left hanging from its anchor: it falls slack to about half its
// length, swings down to hang straight and fades away. Its loose end.
function dangle(p, anchor, end) {
    const len0 = Math.hypot(end.x - anchor.x, end.y - anchor.y);
    const theta0 = Math.atan2(end.x - anchor.x, end.y - anchor.y);
    const len = len0 * (1 - 0.55 * ease(p / 0.3));
    const theta = theta0 * Math.cos(2 * Math.PI * 1.2 * p) * Math.exp(-3 * p);
    return { x: anchor.x + len * Math.sin(theta), y: anchor.y + len * Math.cos(theta) };
}
