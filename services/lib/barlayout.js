.pragma library

// Which bar items sit where: { left, center, right }, each a list of item
// names in order. An item in none of them isn't on the bar ("unused").

var ITEMS = ["vesta", "workspaces", "clock", "media", "tray", "bell", "indicators"];
var ZONES = ["left", "center", "right"];
var DEFAULT = { left: ["vesta", "workspaces"], center: ["clock", "media"], right: ["tray", "bell", "indicators"] };

// The layout to draw from the saved one. Nothing saved yet (or not an
// object): today's bar, minus anything the older `barHidden` hid. Unknown
// names, repeats and non-lists from a hand edit are dropped.
function normalize(saved, hidden) {
    const usable = saved !== null && typeof saved === "object" && !Array.isArray(saved)
        && ZONES.some(z => Array.isArray(saved[z]));
    const gone = Array.isArray(hidden) ? hidden : [];
    const source = usable ? saved : DEFAULT;
    const seen = {};
    const out = {};
    for (const z of ZONES) {
        out[z] = (Array.isArray(source[z]) ? source[z] : []).filter(name => {
            if (ITEMS.indexOf(name) < 0 || seen[name] || (!usable && gone.indexOf(name) >= 0))
                return false;
            seen[name] = true;
            return true;
        });
    }
    return out;
}

// Items on no zone, in ITEMS order.
function unused(layout) {
    return ITEMS.filter(name => !ZONES.some(z => layout[z].indexOf(name) >= 0));
}

// A new layout with `name` taken out of wherever it is and put in `zone`
// ("left", "center", "right" or "unused") at `index` among that zone's other
// items (clamped).
function move(layout, name, zone, index) {
    const out = {};
    for (const z of ZONES)
        out[z] = layout[z].filter(n => n !== name);
    if (ZONES.indexOf(zone) >= 0) {
        const i = Math.max(0, Math.min(index, out[zone].length));
        out[zone].splice(i, 0, name);
    }
    return out;
}
