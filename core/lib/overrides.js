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
    if (!isEntry(o) || !plainObject(o.value) || !plainObject(o.base))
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

function plainObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

// A monitor override value Vesta can apply: an object with a boolean
// `enabled` and, when on, a string mode and position and a finite scale.
// A hand edit could hold anything; one that fails this is dropped.
function validMonitorValue(v) {
    if (!plainObject(v) || typeof v.enabled !== "boolean")
        return false;
    if (!v.enabled)
        return true;
    return typeof v.mode === "string" && typeof v.position === "string" && typeof v.scale === "number" && isFinite(v.scale);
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

// Applying `value` (a monitor override) would leave no screen on: it turns
// the monitor off and no other monitor in `monitors` (`hyprctl monitors all
// -j` entries) is on. `turnedOff`: descriptions already turned off since
// that read (earlier overrides in the same check), counted as off. Such an
// override is kept but not applied.
function wouldBlackout(monitors, description, value, turnedOff) {
    if (value === null || typeof value !== "object" || value.enabled !== false)
        return false;
    const off = turnedOff ?? [];
    return !monitors.some(m => m.description !== description && !m.disabled && !off.includes(m.description));
}

// The held monitor change saved on disk ({ description, previous }), or
// null if there is none or it isn't one.
function parseHeld(text) {
    try {
        const p = JSON.parse(String(text));
        if (typeof p?.description === "string" && validMonitorValue(p.previous))
            return { description: p.description, previous: p.previous };
    } catch (e) {}
    return null;
}

// The Lua line for a monitor, picked by description since names can change.
// Only `enabled: false` turns it off (validMonitorValue checks the rest).
function monitorLua(description, v) {
    const out = 'output = ' + quote("desc:" + description);
    if (v.enabled === false)
        return "hl.monitor({ " + out + ", disabled = true })";
    return "hl.monitor({ " + out + ", mode = " + quote(v.mode) + ", position = " + quote(v.position) + ", scale = " + quote(String(v.scale)) + " })";
}

// The value in a `hyprctl getoption -j` reply; undefined if not understood.
function optionValue(json) {
    if (json === null || typeof json !== "object")
        return undefined;
    for (const k of ["str", "int", "float", "bool"])
        if (k in json)
            return json[k];
    return undefined;
}

// Lua that sets an option: "input:touchpad:natural_scroll" → nested tables.
// null for a value that isn't a string, finite number or boolean: a
// hand-edited value could otherwise smuggle Lua into the eval.
function optionLua(key, value) {
    if (!validOptionValue(value))
        return null;
    const v = typeof value === "string" ? quote(value) : String(value);
    const parts = key.split(":");
    let lua = parts[parts.length - 1] + " = " + v;
    for (let i = parts.length - 2; i >= 0; i--)
        lua = parts[i] + " = { " + lua + " }";
    return "hl.config({ " + lua + " })";
}

// After a hand edit of the overrides: if Hyprland still holds the old
// entry's value, that value is ours, not the config's, so the edited entry
// is applied rather than dropped.
function decideEdited(o, prev, live, monitor) {
    const d = monitor ? (x) => decideMonitor(x, live, false) : (x) => decide(x, live);
    const now = d(o);
    if (now === "drop" && isEntry(o) && isEntry(prev) && d(prev) === "keep")
        return "reapply";
    return now;
}

// An option key safe to put in a hyprctl batch and in Lua, e.g.
// "input:touchpad:natural_scroll". A hand-edited key could hold anything.
function validOptionKey(key) {
    return /^[A-Za-z0-9_.-]+(:[A-Za-z0-9_.-]+)*$/.test(key);
}

// An option value that can be written as Lua: a string (quoted), a finite
// number or a boolean.
function validOptionValue(v) {
    return typeof v === "string" || typeof v === "boolean" || (typeof v === "number" && isFinite(v));
}

// The argument to `hyprctl -j --batch` that reads these options, then (if
// asked) every monitor.
function readBatch(keys, monitors) {
    const cmds = keys.map(k => "getoption " + k);
    if (monitors)
        cmds.push("monitors all");
    return cmds.join("; ");
}

// A batch reply, one value per command: hyprctl puts two blank lines between
// replies. A reply that isn't JSON ("no such option") is undefined; a reply
// with the wrong number of parts is null.
function batchReplies(text, n) {
    const parts = String(text).replace(/\s+$/, "").split("\n\n\n");
    if (parts.length !== n)
        return null;
    return parts.map(p => {
        try {
            return JSON.parse(p);
        } catch (e) {
            return undefined;
        }
    });
}

// The overrides one check looks at: all of them, or when a monitor was
// just plugged in, every monitor override (each is re-applied if it
// differs, never dropped), since the new screen may change what the
// blackout guard allowed before.
function toCheck(all, plugged) {
    const out = {};
    for (const k of Object.keys(all ?? {}))
        if (!plugged || k.startsWith("monitor:"))
            out[k] = all[k];
    return out;
}

function quote(s) {
    return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
}
