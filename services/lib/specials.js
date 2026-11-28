.pragma library

// Decisions for special workspaces (background apps, minimised, scratchpad)
// and the layout picker. Pure: Specials.qml and the components do the
// dispatching. A window here is a Windows.list entry
// ({ address, appClass, workspace (id, negative for special), workspaceName }).

var RESERVED = ["minimized", "scratchpad"];
var LAYOUTS = ["dwindle", "master", "scrolling", "monocle"];

// Names become `special:<name>`; Hyprland is fine with more, but this keeps
// names easy to type in a bind line and safe inside a Lua string.
var NAME_RE = /^[A-Za-z0-9_-]+$/;

function str(v) {
    return v === undefined || v === null ? "" : String(v).trim();
}

// "" when the entry can be saved next to `others`, else what's wrong.
function validateApp(app, others) {
    const name = str(app?.name);
    if (!NAME_RE.test(name))
        return "Name can only use letters, digits, - and _";
    if (RESERVED.indexOf(name) !== -1)
        return "Name is reserved";
    if ((others ?? []).some(o => str(o?.name) === name))
        return "Name already used";
    if (str(app?.class) === "")
        return "Window class is empty";
    // One class, one app: otherwise the first entry would keep pulling the
    // window away from the second.
    const cls = str(app?.class).toLowerCase();
    if ((others ?? []).some(o => str(o?.class).toLowerCase() === cls))
        return "Window class already used";
    return "";
}

// The setting as saved, cleaned: bad entries and later duplicates dropped.
// A list read back from settings.json reaches JS as an array-like object
// (Array.isArray is false), so anything with a numeric length counts.
function normalizeApps(raw) {
    if (raw === null || typeof raw !== "object" || typeof raw.length !== "number")
        return [];
    const out = [];
    for (const a of Array.from(raw)) {
        const app = { name: str(a?.name), command: str(a?.command), class: str(a?.class) };
        if (validateApp(app, out) === "")
            out.push(app);
    }
    return out;
}

// Settings page drafts: [{ name, command, class, orig }], `orig` being the
// saved entry a draft came from (null for a new one). A draft clashing with
// another draft, as edited or as saved, is invalid, so renaming one app onto
// another's name never drops the other.
function draftFields(d) {
    return { name: str(d?.name), command: str(d?.command), class: str(d?.class) };
}

function draftErrors(drafts) {
    return drafts.map((d, i) => {
        const others = [];
        drafts.forEach((o, j) => {
            if (j === i)
                return;
            others.push(draftFields(o));
            if (o.orig)
                others.push(o.orig);
        });
        return validateApp(draftFields(d), others);
    });
}

// What to save: each valid draft, and the saved version of an invalid one.
function savedFromDrafts(drafts) {
    const errors = draftErrors(drafts);
    const list = drafts.map((d, i) => errors[i] === "" ? draftFields(d) : d.orig).filter(e => e);
    return normalizeApps(list);
}

function specialOf(workspaceName) {
    const n = str(workspaceName);
    return n.indexOf("special:") === 0 ? n.slice(8) : "";
}

function appFor(window, apps) {
    const c = str(window?.appClass).toLowerCase();
    if (c === "")
        return null;
    return apps.find(a => a.class.toLowerCase() === c) ?? null;
}

// Background-app windows out of place: on a regular workspace. One the user
// put in a special workspace (minimised, the scratchpad, one of their own)
// stays there.
function strays(windows, apps) {
    const out = [];
    for (const w of windows) {
        const app = appFor(w, apps);
        if (!app)
            continue;
        if (specialOf(w.workspaceName) !== "")
            continue;
        out.push({ address: w.address, name: app.name });
    }
    return out;
}

// What SUPER+H (`special` "minimized") or SUPER+Shift+S ("scratchpad") does
// to the focused window: "send" it to that special workspace, or "restore" it
// from there to `regularId`, the regular workspace active on its monitor.
function hideAction(window, regularId, special) {
    if (!window || !window.address)
        return null;
    if (specialOf(window.workspaceName) === special)
        return { kind: "restore", workspace: regularId };
    return { kind: "send" };
}

// Picking a background app (menu or launcher). `shownSpecial` is the special
// workspace shown on the focused monitor ("" if none). A toggle shows it,
// or hides it when it is the one shown and nothing had to be fetched.
function pickPlan(app, windows, shownSpecial) {
    const shown = shownSpecial === app.name;
    const mine = windows.filter(w => appFor(w, [app]) !== null);
    if (mine.length === 0)
        return { start: true, fetch: "", toggle: !shown };
    const home = mine.find(w => specialOf(w.workspaceName) === app.name);
    if (home)
        return { start: false, fetch: "", toggle: true };
    return { start: false, fetch: mine[0].address, toggle: !shown };
}

// What SUPER+Z does: "close" the open menu, "hide" the background app's
// special workspace showing on this monitor (`shownSpecial`), else "open".
function menuKeyAction(menuOpen, shownSpecial, apps) {
    if (menuOpen)
        return "close";
    if (shownSpecial !== "" && apps.some(a => a.name === shownSpecial))
        return "hide";
    return "open";
}

function layoutIndex(current, step) {
    const i = Math.max(0, LAYOUTS.indexOf(current));
    const n = LAYOUTS.length;
    return ((i + step) % n + n) % n;
}

// The `workspace` a runtime hl.workspace_rule needs: a special workspace by
// its name, a regular one by its id (on Hyprland 0.57 a "name:<n>" rule made
// at runtime didn't change the workspace, a plain "<id>" did).
function layoutRuleTarget(workspaceName, id) {
    return String(workspaceName).indexOf("special:") === 0 ? workspaceName : String(id);
}

function layoutRuleLua(target, layout) {
    return 'hl.workspace_rule({ workspace = "' + target + '", layout = "' + layout + '" })';
}

// Layouts picked with the layout picker, by rule target:
// { target: { layout, base, used } }. `base` is the layout the workspace had
// before its first pick (the Hyprland config's), `used` whether a window has
// been on it since. A pick outlives Hyprland reloads (a mode switch reloads)
// and goes once its workspace has had windows and is empty again.

// `live`: the workspace's layout now, kept as the base by the first pick.
// Picking the base again forgets the pick.
function pickLayout(picks, target, layout, live) {
    const next = Object.assign({}, picks);
    const old = next[target];
    const base = old ? old.base : live;
    if (layout === base)
        delete next[target];
    else
        next[target] = { layout: layout, base: base, used: old ? old.used : false };
    return next;
}

// Against the windows now open (Windows.list entries): { picks, reset, changed }.
// `reset`: [{ target, layout }] for each workspace that emptied, back to its
// base; a pick whose workspace never had a window waits for one.
function settlePicks(picks, windows) {
    const full = {};
    for (const w of windows)
        full[layoutRuleTarget(w.workspaceName, w.workspace)] = true;
    const next = {};
    const reset = [];
    let changed = false;
    for (const target of Object.keys(picks)) {
        const p = picks[target];
        if (full[target]) {
            next[target] = p.used ? p : { layout: p.layout, base: p.base, used: true };
            changed = changed || !p.used;
        } else if (p.used) {
            reset.push({ target: target, layout: p.base });
            changed = true;
        } else {
            next[target] = p;
        }
    }
    return { picks: next, reset: reset, changed: changed };
}

// Picks read back from the cache file, cleaned: a target goes into Lua, so
// only a workspace id or special:<name> is kept, and only known layouts.
function normalizePicks(raw) {
    const out = {};
    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out;
    for (const target of Object.keys(raw)) {
        const p = raw[target];
        if (!/^(-?[0-9]+|special:[A-Za-z0-9_-]+)$/.test(target) || p === null || typeof p !== "object")
            continue;
        if (LAYOUTS.indexOf(p.layout) === -1 || LAYOUTS.indexOf(p.base) === -1)
            continue;
        out[target] = { layout: p.layout, base: p.base, used: p.used === true };
    }
    return out;
}
