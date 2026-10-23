.pragma library

// Colour roles every palette must define. Components only ever use these
// names, so any palette (preset, wallpaper-generated, or a mode's own) can
// stand in for any other.
var ROLES = ["base", "surface", "overlay", "text", "subtext", "accent", "onAccent", "urgent"];

var HEX = /^#[0-9a-fA-F]{6}$/;

// Returns the palette if it's complete, else null. The wallpaper palette is
// written by another program and may be half-written when we read it, so a
// partial palette is rejected outright instead of leaving some colours blank.
function validate(obj) {
    if (obj === null || typeof obj !== "object")
        return null;
    for (const role of ROLES) {
        if (typeof obj[role] !== "string" || !HEX.test(obj[role]))
            return null;
    }
    return obj;
}
