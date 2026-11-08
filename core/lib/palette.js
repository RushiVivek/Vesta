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

// Roles a palette may add, each mapped to the required role it copies when
// missing. A comic mode wants true black lines and a second accent; Normal
// palettes (and the user's wallpaper ones) don't carry them, so they borrow.
var OPTIONAL_ROLES = { ink: "base", highlight: "accent" };

// validate(), then a copy with every missing or bad optional role filled in.
// Only required roles decide validity.
function complete(obj) {
    if (!validate(obj))
        return null;
    const out = Object.assign({}, obj);
    for (const role in OPTIONAL_ROLES) {
        if (typeof out[role] !== "string" || !HEX.test(out[role]))
            out[role] = out[OPTIONAL_ROLES[role]];
    }
    return out;
}

// Where Normal's palette comes from, as a path relative to a known folder:
// "palettes/<family>-<scheme>.json" in the shell, or
// "wallpaper/palette-<scheme>.json" in the cache (written by the wallpaper
// picker). Anything but "light" is dark: dark is the default look.
function source(palette, scheme) {
    const look = scheme === "light" ? "light" : "dark";
    if (palette === "wallpaper")
        return "wallpaper/palette-" + look + ".json";
    return "palettes/" + palette + "-" + look + ".json";
}

function fallbackSource(scheme) {
    return source("catppuccin", scheme);
}

// The palette to use after reading `src`. A bad read of the same source we
// already show (e.g. the wallpaper file caught mid-rewrite) keeps the
// current colours; a bad read of a new source, or before anything loaded,
// uses the fallback.
function next(current, currentSrc, parsed, src, fallback) {
    if (parsed)
        return parsed;
    if (current && currentSrc === src)
        return current;
    return fallback;
}
