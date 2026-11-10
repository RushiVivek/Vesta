.pragma library

// Rules for notifications, kept free of Quickshell so they can be tested.

var MAX_HISTORY = 100;
var DEFAULT_TIMEOUT_MS = 5000;

// How long a popup stays, in ms (0 = until dismissed). Apps send seconds;
// 0 means "never expire", and a negative value means "you decide".
// Critical notifications always wait for the user.
function timeoutMs(expireTimeoutSeconds, critical, defaultMs = DEFAULT_TIMEOUT_MS) {
    if (critical || expireTimeoutSeconds === 0)
        return 0;
    if (expireTimeoutSeconds > 0)
        return Math.round(expireTimeoutSeconds * 1000);
    return defaultMs;
}

// The apps found in history, sorted, for the per-app mute list.
function appsSeen(history) {
    const names = history.map(e => e.appName).filter(n => typeof n === "string" && n !== "");
    return Array.from(new Set(names)).sort();
}

// Ties a history entry to its live notification. Ids restart at 1 each
// time the server starts, so the id alone would let an old entry match a
// new notification after a restart.
function keyOf(session, id) {
    return session + "-" + id;
}

// The part of a notification worth keeping after it's gone. Some apps send
// no summary; the app name is a better heading than nothing. Pictures sent
// as image data arrive as a temporary image:// handle that dies with the
// notification, so only real files are kept (the app icon covers the rest).
function entryOf(n, now, session) {
    const image = n.image ?? "";
    return {
        id: n.id,
        key: keyOf(session, n.id),
        appName: n.appName ?? "",
        appIcon: n.appIcon ?? "",
        image: image.startsWith("/") || image.startsWith("file:") ? image : "",
        summary: n.summary || n.appName || "",
        body: n.body ?? "",
        urgency: n.urgency ?? 1,
        time: now
    };
}

function addEntry(history, entry) {
    return [entry].concat(history).slice(0, MAX_HISTORY);
}

function removeEntry(history, key) {
    return history.filter(e => e.key !== key);
}

// History from disk. The file is ours, but may be cut short by a crash or
// edited by hand, so anything malformed is dropped rather than trusted.
// Accepts a bare list or the saved { history: [...] } object.
function load(text) {
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return [];
    }
    const list = Array.isArray(data) ? data : Array.isArray(data?.history) ? data.history : [];
    return list
        .filter(e => e !== null && typeof e === "object" && typeof e.id === "number" && typeof e.summary === "string")
        .slice(0, MAX_HISTORY)
        // Entries saved before keys existed get one that can't match a live
        // notification.
        .map(e => typeof e.key === "string" ? e : Object.assign({}, e, { key: "saved-" + (e.time ?? 0) + "-" + e.id }));
}

// Do-not-disturb silences popups, but critical notifications are the ones
// that must not be missed.
function showPopup(dnd, critical) {
    return !dnd || critical;
}

// An entry's action can only run while its notification is still live in
// this session; after a restart, clicking old entries does nothing.
function canInvoke(liveKeys, key) {
    return liveKeys.indexOf(key) !== -1;
}

// Left click runs the default action and nothing else: an app's first
// action may well be "Delete" or "Decline".
function defaultAction(actions) {
    return actions.find(a => a.identifier === "default") ?? null;
}

// A name and its last dotted part, lower case: "org.kde.okular" also
// answers to "okular". A ".desktop" ending is dropped.
function nameForms(name) {
    const n = String(name || "").toLowerCase().replace(/\.desktop$/, "");
    if (n === "")
        return [];
    const last = n.split(".").pop();
    return last !== n ? [n, last] : [n];
}

// The window to bring forward for a notification's app, by its desktop
// entry or app name against each window's class (`hyprctl clients -j`):
// the most recently used match, or "" when no window matches.
function appWindow(clients, desktopEntry, appName) {
    const wanted = nameForms(desktopEntry).concat(nameForms(appName));
    if (!Array.isArray(clients) || wanted.length === 0)
        return "";
    let best = null;
    for (const c of clients) {
        const forms = nameForms(c.class).concat(nameForms(c.initialClass));
        if (!forms.some(f => wanted.indexOf(f) >= 0))
            continue;
        if (best === null || c.focusHistoryID < best.focusHistoryID)
            best = c;
    }
    return best ? String(best.address) : "";
}

// A window address from Hyprland's urgent event ("55a9…", no 0x) as the
// focus dispatcher wants it; "" for anything that isn't hex.
function windowAddress(raw) {
    const hex = String(raw || "").replace(/^0x/, "");
    return /^[0-9a-fA-F]+$/.test(hex) ? "0x" + hex : "";
}

// Why each popup left (key -> "clicked" | "cleared" | "timeout" | "closed"),
// for the mode's exit animation. A copy; the first reason for a key wins
// (a click that then closes the notification is still a click).
function leave(map, key, reason) {
    const next = Object.assign({}, map);
    if (!(key in next))
        next[key] = reason;
    return next;
}

// The reasons still worth keeping: for live notifications and ones still
// popping (a clicked one has left the live list by the time it closes).
function keepReasons(map, liveKeys, poppingKeys) {
    const keep = {};
    for (const k of liveKeys.concat(poppingKeys)) {
        if (k in map)
            keep[k] = map[k];
    }
    return keep;
}

// Closing a popup's notification removes it (and its exit animation) at
// once, so a clicked popup is closed for good only once its exit has played:
// `pending` maps key -> when to close it.
function closeLater(pending, key, now, ms) {
    const next = Object.assign({}, pending);
    next[key] = now + ms;
    return next;
}

// The keys whose time has come, and what's still waiting.
function dueCloses(pending, now) {
    const due = [], rest = {};
    for (const k of Object.keys(pending)) {
        if (pending[k] <= now)
            due.push(k);
        else
            rest[k] = pending[k];
    }
    return { due: due, pending: rest };
}
