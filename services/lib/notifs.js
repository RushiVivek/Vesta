.pragma library

// Rules for notifications, kept free of Quickshell so they can be tested.

var MAX_HISTORY = 100;
var DEFAULT_TIMEOUT_MS = 5000;

// How long a popup stays, in ms (0 = until dismissed). Apps send seconds;
// 0 means "never expire", and a negative value means "you decide".
// Critical notifications always wait for the user.
function timeoutMs(expireTimeoutSeconds, critical) {
    if (critical || expireTimeoutSeconds === 0)
        return 0;
    if (expireTimeoutSeconds > 0)
        return Math.round(expireTimeoutSeconds * 1000);
    return DEFAULT_TIMEOUT_MS;
}

// The part of a notification worth keeping after it's gone. Some apps send
// no summary; the app name is a better heading than nothing.
function entryOf(n, now) {
    return {
        id: n.id,
        appName: n.appName ?? "",
        appIcon: n.appIcon ?? "",
        image: n.image ?? "",
        summary: n.summary || n.appName || "",
        body: n.body ?? "",
        urgency: n.urgency ?? 1,
        time: now
    };
}

function addEntry(history, entry) {
    return [entry].concat(history).slice(0, MAX_HISTORY);
}

function removeEntry(history, id) {
    return history.filter(e => e.id !== id);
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
        .slice(0, MAX_HISTORY);
}

// Do-not-disturb silences popups, but critical notifications are the ones
// that must not be missed.
function showPopup(dnd, critical) {
    return !dnd || critical;
}

// After a restart the apps behind old entries are gone; their actions can't
// be run, so clicking those entries does nothing.
function canInvoke(liveIds, id) {
    return liveIds.indexOf(id) !== -1;
}
