.pragma library

// Where each card of the wallpaper picker's carousel sits. `d` is how far a
// card is from the middle one (negative: left), `w` the middle card's width.
// x/y are offsets of the card's centre from the middle; z orders the cards;
// rotY (3D turn) and rot (tilt) are degrees; dim darkens a card (0-1).
// Flat, cover, arc and deck draw cards; slices has its own layout (slices()).
// Values come from the approved mockup (a 300 px card) and scale with `w`.
// Any other style is drawn flat.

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

// The mockup's card width, which its pixel values were drawn for.
var MOCK_W = 300;

function sign(d) {
    return d < 0 ? -1 : 1;
}

// Cover flow: neighbours turn away like album covers, the middle faces you.
// There is no perspective, so depth (the mockup's translateZ) is a shrink.
function cover(d, w) {
    const a = Math.abs(d);
    const k = w / MOCK_W;
    const far = a > 3;
    const e = far ? 4 : a;
    return {
        x: a === 0 ? 0 : sign(d) * (130 + e * 75) * k,
        y: 0,
        z: far ? 0 : 10 - a,
        scale: 1 - e * 0.1,
        rotY: a === 0 ? 0 : -sign(d) * 55,
        rot: 0,
        opacity: far ? 0 : 1 - a * 0.15,
        dim: 0
    };
}

// Arc: cards ride a curve like a dial, tilting outwards.
var ARC_SCALE = [1, 0.7, 0.5];

function arc(d, w) {
    const a = Math.abs(d);
    const k = w / MOCK_W;
    const far = a > 2;
    const e = far ? 3 : a;
    return {
        // A little tighter than the mockup, whose stage was narrower.
        x: (far ? sign(d) * 3 : d) * 128 * k,
        y: e * e * 18 * k,
        z: far ? 0 : 10 - a,
        scale: far ? 0.4 : ARC_SCALE[a],
        rotY: 0,
        rot: (far ? sign(d) * 3 : d) * 16,
        opacity: far ? 0 : 1 - a * 0.2,
        dim: 0
    };
}

// Deck: the middle card on top, the others stacked and fanned behind it.
function deck(d, w) {
    const a = Math.abs(d);
    const k = w / MOCK_W;
    const far = a > 3;
    const e = far ? 4 : a;
    const s = a === 0 ? 0 : sign(d);
    return {
        x: s * e * 46 * k,
        y: -e * 8 * k,
        z: far ? 0 : 10 - a,
        scale: 1 - e * 0.08,
        rotY: 0,
        rot: s * e * 4,
        opacity: far ? 0 : 1 - a * 0.1,
        dim: a === 0 ? 0 : 0.3
    };
}

function place(style, d, w) {
    if (style === "cover")
        return cover(d, w);
    if (style === "arc")
        return arc(d, w);
    if (style === "deck")
        return deck(d, w);
    return flat(d, w);
}

// Whether a card at `d` shows (and can be clicked).
function visible(style, d) {
    return Math.abs(d) <= reach(style);
}

// How many cards a style shows on each side of the middle one.
function reach(style) {
    if (style === "cover" || style === "deck" || style === "slices")
        return 3;
    return 2;
}

// Slices: `n` (odd) slanted strips side by side across `total` px, the one at
// index `current` wide (the mockup's 420 against 70) and the rest narrow.
// Returns [{ x, width, open }], x the left edge from the row's start; the
// widths add up to `total`.
function slices(n, total, current) {
    const unit = total / (420 + (n - 1) * 70);
    const out = [];
    let x = 0;
    for (let i = 0; i < n; i++) {
        const open = i === current;
        const width = (open ? 420 : 70) * unit;
        out.push({ x: x, width: width, open: open });
        x += width;
    }
    return out;
}

// The slant of every slice's sides in px (the mockup's 40), for a row of
// `n` slices `total` px wide.
function slant(total, n) {
    return 40 * total / (420 + (n - 1) * 70);
}
