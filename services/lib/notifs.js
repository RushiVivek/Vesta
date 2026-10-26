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
