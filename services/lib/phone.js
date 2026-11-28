.pragma library

// The phone's states and how keys and buttons move between them. A state is
// { centre, pinned, hidden, focused, app }:
//   centre   open in the middle of the screen (never while pinned)
//   pinned   docked on the right edge
//   hidden   pinned but put away until the next SUPER+A
//   focused  the docked phone holds the keyboard
//   app      what it shows: "home" or an app
//   sub      a screen inside the app ("" = its main one), e.g. a note
//            being edited; Esc and back leave it first
// Every function returns a new state and leaves the old one alone.

var APPS = ["home", "music", "kdeconnect", "clock", "calendar", "weather", "notes",
    "gallery", "camera", "clipboard", "calculator"];

function appOf(name) {
    return APPS.indexOf(name) !== -1 ? name : "home";
}

function with_(s, change) {
    return Object.assign({}, s, change);
}

// SUPER+A. Docked, it only ever moves the keyboard (to the phone, or back);
// in the middle it opens and closes.
function toggle(s) {
    if (s.pinned) {
        if (s.hidden || !s.focused)
            return with_(s, { hidden: false, focused: true });
        return with_(s, { focused: false });
    }
    return with_(s, { centre: !s.centre, app: "home", sub: "" });
}

// Opened into an app (IPC, the bar, a key). Docked, it shows the app and
// takes the keyboard.
function open(s, app) {
    if (s.pinned)
        return with_(s, { hidden: false, focused: true, app: appOf(app), sub: "" });
    return with_(s, { centre: true, app: appOf(app), sub: "" });
}

// A click on the docked phone: it takes the keyboard and stays where it
// was (the note or picture you had open). Only a docked phone does this.
function focus(s) {
    if (!s.pinned)
        return s;
    return with_(s, { hidden: false, focused: true });
}

// Put away from outside (a click elsewhere, another panel opening). A docked
// phone stays docked and only lets go of the keyboard.
function close(s) {
    if (s.pinned)
        return with_(s, { focused: false });
    return with_(s, { centre: false, app: "home", sub: "" });
}

// Moving between the home screen and apps inside the phone.
function goTo(s, app) {
    return with_(s, { app: appOf(app), sub: "" });
}

// Esc: out of a screen inside the app first, then back to the home screen; then let go of the keyboard (docked)
// or close (in the middle).
function esc(s) {
    if (s.sub !== "")
        return with_(s, { sub: "" });
    if (s.app !== "home")
        return with_(s, { app: "home" });
    return close(s);
}

// Shift+Esc: put the docked phone away until the next SUPER+A.
function shiftEsc(s) {
    if (s.pinned && s.focused)
        return with_(s, { hidden: true, focused: false });
    return s;
}

function pin(s) {
    return with_(s, { centre: false, pinned: true, hidden: false, focused: true });
}

function unpin(s) {
    return with_(s, { centre: true, pinned: false, hidden: false, focused: false });
}

// The pin key: pins it (from the middle or closed), or unpins it back into
// the middle.
function togglePin(s) {
    return s.pinned ? unpin(s) : pin(s);
}

// SUPER+Shift+A: pins it; when it's already pinned, unpins and closes it
// (the pin button instead floats it into the middle).
function pinKey(s) {
    if (!s.pinned)
        return pin(s);
    return with_(s, { centre: false, pinned: false, hidden: false, focused: false, app: "home", sub: "" });
}

// phone.json: { pinned, hidden, monitor }. Anything odd counts as unset.
function parseState(text) {
    let o = null;
    try {
        o = JSON.parse(text);
    } catch (e) {}
    const ok = o !== null && typeof o === "object";
    return {
        pinned: ok && o.pinned === true,
        hidden: ok && o.hidden === true,
        monitor: ok && typeof o.monitor === "string" ? o.monitor : ""
    };
}

// Whether letting go of the keyboard through `action` gives it back to the
// window it came from. Only keys do (and a paste, which must land where you
// were): after a click elsewhere, or another panel opening, the keyboard is
// already where it should go, and sending it back could pull you to another
// workspace.
function handsBack(action) {
    return action === "toggle" || action === "esc" || action === "hide" || action === "paste"
        || action === "pinKey";
}

// Why the centre phone comes or goes (Choreography.reason): pinning and
// unpinning move it to or from the dock ("dock"); a screenshot or recording
// wants it gone at once ("shot").
function centreReason(action) {
    if (action === "pin" || action === "unpin" || action === "pinKey")
        return "dock";
    return action === "shot" ? "shot" : "";
}

// The window to give the keyboard back to: the one it came from, if it's
// still open on a workspace you're looking at; else the most recently used
// window there (or any window there). Focusing a window on another workspace would switch you to
// it, so after a workspace switch the one it came from is left alone.
// windows: [{ address, workspace }]; shown: workspace ids on screen; order:
// addresses, most recently used first.
function handBack(prev, windows, shown, order) {
    const here = w => w && shown.indexOf(w.workspace) !== -1;
    const byAddress = a => windows.find(w => w.address === a);
    if (prev !== "" && here(byAddress(prev)))
        return prev;
    const recent = order.find(a => here(byAddress(a)));
    if (recent !== undefined)
        return recent;
    // One not used since the shell started still beats leaving it to
    // Hyprland, which goes back to the last window it had, wherever it is.
    return windows.find(here)?.address ?? "";
}

// The monitor the docked phone sits on: the one it was pinned on while it's
// connected, else the focused one, else any.
function dockScreen(saved, names, focused) {
    if (saved !== "" && names.indexOf(saved) !== -1)
        return saved;
    return focused !== "" ? focused : (names[0] ?? "");
}

// The home screen's number keys: 1–9 open the 1st–9th app shown, 0 the
// 10th. "" for any other key, or a number with no app.
function appForKey(listed, key) {
    const i = "1234567890".indexOf(key);
    return key.length === 1 && i !== -1 && i < listed.length ? listed[i] : "";
}

// The time as the bar shows it: 24-hour "07:09", or 12-hour "3:24" with
// its "AM" / "PM" apart, so a mode can set it small beside the hours.
function clockFace(hours, minutes, h24) {
    var mm = (minutes < 10 ? "0" : "") + minutes;
    if (h24)
        return { time: (hours < 10 ? "0" : "") + hours + ":" + mm, ap: "" };
    var h = hours % 12 === 0 ? 12 : hours % 12;
    return { time: h + ":" + mm, ap: hours < 12 ? "AM" : "PM" };
}

// What to do once a Vesta panel that held the keyboard has let it go (see
// services/FocusReturn.qml). Hyprland gives the keyboard back to the last
// window it had, even on another workspace, which switches you there. So if
// you switched workspace while the panel held it: return to where you were
// if Hyprland pulled you back, else give the keyboard to `target` (a window
// on the workspace you're on, from handBack), if any.
// start / release / now: the workspace when the panel took the keyboard,
// when it let go, and a moment after.
function afterRelease(start, release, now, target) {
    if (release === start)
        return { act: "none" };
    if (now !== release)
        return { act: "workspace", workspace: release };
    return target !== "" ? { act: "focus", window: target } : { act: "none" };
}

// The phone's wallpaper in a mode: its own (map: mode -> path), else, for
// Normal, the one set before modes had their own (`legacy`). "" = the
// desktop's.
function wallpaperFor(map, legacy, mode) {
    if (map && mode in map)
        return map[mode];
    return mode === "normal" ? (legacy || "") : "";
}

// A copy of a per-mode map with one mode's value set.
function withMode(map, mode, value) {
    const next = Object.assign({}, map || {});
    next[mode] = value;
    return next;
}

// Whether the phone's wallpaper is darkened in a mode (on unless turned off).
function dimFor(map, mode) {
    return !(map && map[mode] === false);
}
