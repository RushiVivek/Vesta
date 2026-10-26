.pragma library

// Where each card of the wallpaper picker's carousel sits. `d` is how far a
// card is from the middle one (negative: left), `w` the middle card's width.
// x/y are offsets of the card's centre from the middle; z orders the cards;
// rotY (3D turn) and rot (tilt) are degrees; dim darkens a card (0-1).
// Only "flat" exists so far; any other style is drawn flat.

// Flat: the middle card big, neighbours shrinking and fading to the sides.
// Steps in card widths from the middle; slightly overlapping, like the mockup.
var FLAT_SCALE = [1, 0.62, 0.42];
var FLAT_STEP = [0, 0.64, 1.08, 1.36];

function flat(d, w) {
    const a = Math.abs(d);
    const sign = d < 0 ? -1 : 1;
    // Past the last one shown: parked just beyond it, invisible.
    const far = a > 2;
    return {
        x: sign * FLAT_STEP[far ? 3 : a] * w,
        y: 0,
        z: far ? 0 : 10 - a,
        scale: far ? 0.3 : FLAT_SCALE[a],
        rotY: 0,
        rot: 0,
        opacity: far ? 0 : 1 - a * 0.22,
        dim: 0
    };
}

function place(style, d, w) {
    return flat(d, w);
}

// Whether a card at `d` shows (and can be clicked).
function visible(style, d) {
    return Math.abs(d) <= reach(style);
}

// How many cards a style shows on each side of the middle one.
function reach(style) {
    return 2;
}
