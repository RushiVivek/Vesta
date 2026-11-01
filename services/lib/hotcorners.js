.pragma library

// The hot corners' settings, checked on load (components/hotcorners/).
// Pure, so it's tested on its own (tests/tst_hotcorners.qml).

const CORNERS = ["topLeft", "topRight", "bottomLeft", "bottomRight"];
const ACTIONS = ["none", "focus", "grid", "special", "app", "command"];

// These need something to act on; without it the corner would do nothing
// anyway, so it's switched off instead of left half-set.
const NEEDS_ARG = ["special", "app", "command"];

// Each corner as { action, arg }: unknown actions and ones missing their
// argument become "none"; arg is always a string.
function normalizeCorners(raw) {
    const r = raw && typeof raw === "object" ? raw : {};
    const out = {};
    for (const name of CORNERS) {
        const c = r[name];
        if (!c || typeof c !== "object") {
            out[name] = { action: name === "topLeft" ? "focus" : "none", arg: "" };
            continue;
        }
        const arg = c.arg === undefined || c.arg === null ? "" : String(c.arg);
        let action = ACTIONS.indexOf(c.action) >= 0 ? c.action : "none";
        if (NEEDS_ARG.indexOf(action) >= 0 && arg === "")
            action = "none";
        out[name] = { action: action, arg: arg };
    }
    return out;
}
