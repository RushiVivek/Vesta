.pragma library

// Spider-Man's visit (modes/spiderman/visit): he hangs upside down on the
// web stub drawn in his frames, its top end at (c.x, y) (pose by "top").

// A looping frame list at t ms ("" with no frames: nothing built).
function loopFrame(names, t, frameMs) {
    if (!names || names.length === 0)
        return "";
    return names[Math.floor(Math.max(0, t) / (frameMs ?? 90)) % names.length];
}

// The y at which frame `role` is just out of sight above topInset.
function hiddenY(c, role) {
    return c.topInset - c.metric(role).h * c.scale;
}

function pose(c, role, y) {
    return { role: role, by: "top", x: c.x, y: y, angle: 0, alpha: 1, lines: [], splats: [], word: null };
}

function easeOut(v) {
    const p = Math.max(0, Math.min(1, v));
    return 1 - (1 - p) * (1 - p);
}

function easeIn(v) {
    const p = Math.max(0, Math.min(1, v));
    return p * p;
}
