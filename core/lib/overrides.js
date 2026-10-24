.pragma library

// How Settings remembers what it changed in Hyprland, and whether a saved
// change still applies after a reload (tests/tst_overrides.qml). An entry is
// { value, base }: what we set, and what Hyprland had before the first change.

// JSON equality, with object keys in any order.
function same(a, b) {
    return JSON.stringify(canon(a)) === JSON.stringify(canon(b));
}

function canon(v) {
    if (v === null || typeof v !== "object")
        return v;
    if (Array.isArray(v))
        return v.map(canon);
    const out = {};
    for (const k of Object.keys(v).sort())
        out[k] = canon(v[k]);
    return out;
}

function isEntry(o) {
    return o !== null && typeof o === "object" && "value" in o && "base" in o;
}

// A new override map with `key` set to `value`. The base is the first one
// seen, so going back to it forgets the override.
function record(all, key, value, live) {
    const next = Object.assign({}, all);
    const base = isEntry(next[key]) ? next[key].base : live;
    if (same(value, base))
        delete next[key];
    else
        next[key] = { value: value, base: base };
    return next;
}

// After a reload: "keep" (still applied), "reapply" (reload reset it), or
// "drop" (the user's config changed it to something else).
function decide(o, live) {
    if (!isEntry(o))
        return "drop";
    if (same(live, o.value))
        return "keep";
    if (same(live, o.base))
        return "reapply";
    return "drop";
}

// Same for a monitor { mode, position, scale, enabled }. A plugged monitor is
// always put back. Otherwise the position is ignored when comparing, since
// Hyprland moves monitors around itself; a different position only means the
// change must be applied again.
function decideMonitor(o, live, plugged) {
    const obj = (v) => v !== null && typeof v === "object";
    if (!isEntry(o) || !obj(o.value) || !obj(o.base))
        return "drop";
    if (plugged)
        return same(live, o.value) ? "keep" : "reapply";
    const core = (m) => ({ mode: m.mode, scale: m.scale, enabled: m.enabled });
    if (same(core(live), core(o.value)))
        return live.position === o.value.position ? "keep" : "reapply";
    if (same(core(live), core(o.base)))
        return "reapply";
    return "drop";
}

// One `hyprctl monitors all -j` entry, as the fields we manage.
function monitorState(m) {
    return {
        mode: m.width + "x" + m.height + "@" + Number(m.refreshRate).toFixed(2),
        position: m.x + "x" + m.y,
        scale: m.scale,
        enabled: !m.disabled
    };
}

// The Lua line for a monitor, picked by description since names can change.
function monitorLua(description, v) {
    const out = 'output = ' + quote("desc:" + description);
    if (!v.enabled)
        return "hl.monitor({ " + out + ", disabled = true })";
    return "hl.monitor({ " + out + ", mode = " + quote(v.mode) + ", position = " + quote(v.position) + ", scale = " + quote(String(v.scale)) + " })";
}

// The value in a `hyprctl getoption -j` reply.
function optionValue(json) {
    for (const k of ["str", "int", "float", "bool"])
        if (k in json)
            return json[k];
    return undefined;
}

// Lua that sets an option: "input:touchpad:natural_scroll" → nested tables.
function optionLua(key, value) {
    const v = typeof value === "string" ? quote(value) : String(value);
    const parts = key.split(":");
    let lua = parts[parts.length - 1] + " = " + v;
    for (let i = parts.length - 2; i >= 0; i--)
        lua = parts[i] + " = { " + lua + " }";
    return "hl.config({ " + lua + " })";
}

function quote(s) {
    return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
}
