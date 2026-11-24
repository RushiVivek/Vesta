.pragma library

// Looks `key` up on the current mode, falling back to Normal when the mode
// doesn't define it. With `kind`, looks inside that key (e.g. one entry of
// `choreographies`). `null` counts as defined ("deliberately nothing");
// only `undefined` falls back.
function resolve(defs, current, key, kind) {
    const pick = def => {
        if (!def)
            return undefined;
        const value = def[key];
        return kind === undefined ? value : value?.[kind];
    };
    const own = pick(defs[current]);
    return own !== undefined ? own : pick(defs.normal);
}

// Every way a surface can be drawn (ModeDef.frames). Normal defines all of
// them, so any mode may leave one out.
//   bar     the bar's background
//   panel   any floating window or menu, small or big
//   bubble  a notification
//   osd     the volume / brightness popup
//   pill    a workspace in the bar
//   title   behind a heading (ModeTitle)
//   card    an inner box that stands out (overview workspace, stat card)
//   button  a standalone action button (the power ring's)
//   scrim   the dimmed backdrop behind full-screen views
//   device  the phone's case
//   control a box you press or that holds a value inside a panel (a tile,
//           a button, a choice, a tab, a list row, a text field)
//   track   a slider's or a switch's track
//   knob    a switch's knob
var FRAME_ROLES = ["bar", "panel", "bubble", "osd", "pill", "title", "card", "button", "scrim", "device", "control", "track", "knob", "caption", "tile", "badge", "tag", "strip", "key"];

// The mode actually used: the saved one if it's installed, else Normal.
function effectiveMode(installed, wanted) {
    return installed.indexOf(wanted) !== -1 ? wanted : "normal";
}

// What to tell Hyprland. A mode's Lua only adds settings on top of the user's
// own config, so undoing one means reloading that config. Hyprland reports
// every reload with "configreloaded", which re-applies the current mode;
// that's why a reload is never answered with another reload.
// At "startup", prevLua is what the shell last applied before it stopped;
// Hyprland may still hold it, so anything different is reloaded away.
function hyprActions(prevLua, nextLua, reason) {
    if (reason === "configreloaded")
        return nextLua !== "" ? [["eval", nextLua]] : [];
    // A setting re-applied that comes out the same: nothing to change.
    if (reason === "switch" && prevLua === nextLua)
        return [];
    if (reason === "startup" && prevLua === nextLua)
        return nextLua !== "" ? [["eval", nextLua]] : [];
    if (prevLua !== "")
        return [["reload"]];
    return nextLua !== "" ? [["eval", nextLua]] : [];
}

// The `darwan` commands that put a mode's lock look in place: the theme,
// then each lockSettings key → value, in key order. [] when the mode leaves
// Darwan alone (no lockTheme).
function lockCommands(def) {
    const theme = def?.lockTheme ?? "";
    if (theme === "")
        return [];
    const settings = def.lockSettings ?? {};
    return [["darwan", "set", "lock.theme", theme]].concat(
        Object.keys(settings).sort().map(k => ["darwan", "set", k, String(settings[k])]));
}
