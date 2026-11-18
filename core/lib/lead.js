.pragma library

// Rules for leading workspace switches: a mode with ModeDef.workspaceSwitch
// plays its animation first, then the shell dispatches what the user's bind
// did (core/WorkspaceLead.qml, core/lead.lua).

// A Lua string literal: Hyprland reads dispatches as Lua. Control
// characters become \ddd (three digits, so a digit after one can't join it).
function luaString(s) {
    return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"')
        .replace(/[\x00-\x1f\x7f]/g, c => "\\" + String(c.charCodeAt(0)).padStart(3, "0")) + '"';
}

// The dispatch a rerouted bind stands for. `kind` is what core/lead.lua
// found: "focus" (go to a workspace) or "move" (take the window and follow).
// "" for anything else, so a bad IPC call dispatches nothing.
function dispatchLua(kind, target) {
    const ws = "{ workspace = " + luaString(target) + " }";
    if (kind === "focus")
        return "hl.dsp.focus(" + ws + ")";
    if (kind === "move")
        return "hl.dsp.window.move(" + ws + ")";
    return "";
}

// The workspace id `target` lands on, from the focused monitor's view:
// `here` is its workspace, `ids` its regular workspaces (sorted), and
// `elsewhere` the ids on other monitors. A workspace on another monitor
// moves focus there instead of sliding, so that's null, as is anything we
// can't place (names, "previous", special workspaces): those just dispatch.
function targetId(target, here, ids, elsewhere) {
    const t = String(target);
    let m = /^(\d+)$/.exec(t);
    if (m) {
        const n = parseInt(m[1]);
        return elsewhere.indexOf(n) !== -1 ? null : n;
    }
    // Relative ids, empty workspaces included.
    m = /^r?([+-])(\d+)$/.exec(t);
    if (m)
        return Math.max(1, here + (m[1] === "+" ? 1 : -1) * parseInt(m[2]));
    // Steps through the monitor's workspaces, wrapping round at the ends.
    m = /^[em]([+-])(\d+)$/.exec(t);
    if (m) {
        const list = ids.indexOf(here) === -1 ? ids.concat([here]).sort((a, b) => a - b) : ids;
        if (list.length === 0)
            return null;
        const step = (m[1] === "+" ? 1 : -1) * parseInt(m[2]);
        const at = list.indexOf(here);
        const len = list.length;
        return list[((at + step) % len + len) % len];
    }
    return null;
}

// Which way the view slides: Hyprland slides by workspace id.
function direction(from, to) {
    if (to === null || to === undefined || to === from)
        return 0;
    return to > from ? 1 : -1;
}

// A workspace change Vesta didn't start, on `monitor`. Focusing another
// monitor also reports a workspace, but that monitor's own workspace hasn't
// changed, so there's no slide; nor for special workspaces (ids <= 0).
function followDir(lastActive, monitor, id) {
    if (id <= 0 || !(monitor in lastActive) || lastActive[monitor] === id)
        return 0;
    return id > lastActive[monitor] ? 1 : -1;
}

// What a press does: "lead" plays the windup first; "now" dispatches at
// once; "flush" first sends the switch still winding up, so a quick second
// press is never lost or put ahead of the first. `recent`: a switch went out
// less than a slide ago, so this is a held or mashed key: it goes at once
// (seen as a follow) rather than winding up again.
function goPlan(s) {
    if (s.pending)
        return "flush";
    if (!s.animated || s.dir === 0 || s.recent)
        return "now";
    return "lead";
}

// The Lua applied while a mode leads switches: Hyprland's slide on the
// mode's curve and length (so the overlay, on the same curve, stays in
// step), then core/lead.lua reroutes the user's workspace binds through
// `call`. Hyprland's animation speed is in tenths of a second.
function leadLua(o) {
    const speed = Math.max(0.5, Math.min(2, o.speed));
    const ds = Math.round(o.ms / speed / 100 * 100) / 100;
    const c = o.curve;
    return [
        'hl.curve("vesta_switch", { type = "bezier", points = { {' + c[0] + ", " + c[1] + "}, {" + c[2] + ", " + c[3] + "} } })",
        'hl.animation({ leaf = "workspaces", enabled = true, speed = ' + ds + ', bezier = "vesta_switch", style = "slide" })',
        "VESTA_LEAD = { call = " + luaString(o.call) + " }",
        "dofile(" + luaString(o.script) + ")"
    ].join("\n");
}
