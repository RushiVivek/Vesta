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
