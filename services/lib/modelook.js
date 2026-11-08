.pragma library
// Shares expandHome with the wallpaper picker rather than keeping a copy.
.import "wallpaper.js" as W

// What a mode switch changes outside Vesta's own drawing: the apps' colours
// (matugen), the wallpaper and the cursor. Pure decisions; services/ModeLook.qml
// runs the actions and keeps the state in ~/.local/state/vesta/mode-look.json,
// so the user's own wallpaper and cursor come back even after a crash
// mid-mode.
//
// State: { applied, normalWallpaper, lastWallpaper: { mode: path },
//          gtkCursorBefore }
//   applied          the mode whose look is on the desktop now
//   normalWallpaper  the user's wallpaper to put back ("" = none known)
//   lastWallpaper    each mode's last wallpaper, opened next time
//   gtkCursorBefore  the user's gsettings cursor-theme ("" = none saved)
//
// Actions, run in order:
//   ["matugenJson", path]      app colours from a fixed file
//   ["matugenImage"]           app colours from the current wallpaper again
//   ["wallpaper", path]
//   ["hyprCursor", theme, size]
//   ["gtkCursor", theme]

function str(v) {
    return typeof v === "string" ? v : "";
}

// Anything unreadable (a hand edit, a half-written file) reads as nothing
// saved, never as values to restore.
function parseState(text) {
    let r = null;
    try {
        r = JSON.parse(text);
    } catch (e) {
        r = null;
    }
    if (r === null || typeof r !== "object" || Array.isArray(r))
        r = {};
    const last = {};
    if (r.lastWallpaper && typeof r.lastWallpaper === "object" && !Array.isArray(r.lastWallpaper)) {
        for (const m in r.lastWallpaper) {
            if (str(r.lastWallpaper[m]) !== "")
                last[m] = r.lastWallpaper[m];
        }
    }
    return {
        applied: str(r.applied) || "normal",
        normalWallpaper: str(r.normalWallpaper),
        lastWallpaper: last,
        gtkCursorBefore: str(r.gtkCursorBefore)
    };
}

function copyState(s) {
    return Object.assign({}, s, { lastWallpaper: Object.assign({}, s.lastWallpaper) });
}

// The cursor actions for `mode`. Normal's is the user's own: Hyprland from
// the environment (what it started with); gsettings only when a value was
// saved, since a mode never touched it otherwise.
function cursorActions(def, now, gtkBefore) {
    if (def && def.cursor)
        // No size of its own: the user's, so the cursor keeps its size.
        return [["hyprCursor", def.cursor.theme, def.cursor.size || now.userCursor.size], ["gtkCursor", def.cursor.theme]];
    const out = [["hyprCursor", now.userCursor.theme, now.userCursor.size]];
    if (gtkBefore !== "")
        out.push(["gtkCursor", gtkBefore]);
    return out;
}

// `defs[name]` is { matugen, wallpapers, cursor }, already resolved (null
// where none). `now` is { wallpaper, gtkCursor, home, userCursor: { theme, size } }.
function transition(state, prev, next, defs, now) {
    const st = copyState(state);
    st.applied = next;
    if (prev === next)
        return { state: st, actions: [] };
    // Only Normal's values are the user's; a hop between modes keeps them.
    if (prev === "normal") {
        st.normalWallpaper = now.wallpaper || st.normalWallpaper;
        st.gtkCursorBefore = now.gtkCursor;
    }
    const def = defs[next] || null;
    const actions = [];
    if (next === "normal") {
        if (st.normalWallpaper !== "")
            actions.push(["wallpaper", st.normalWallpaper]);
        else
            actions.push(["matugenImage"]);
    } else if (def) {
        // Colours first: the wallpaper set after it skips matugen in a
        // fixed-colour mode, so nothing overwrites them.
        if (def.matugen)
            actions.push(["matugenJson", def.matugen]);
        if (def.wallpapers)
            actions.push(["wallpaper", st.lastWallpaper[next] || W.expandHome(def.wallpapers.folder, now.home) + "/" + def.wallpapers.first]);
    }
    const cursors = cursorActions(next === "normal" ? null : def, now, st.gtkCursorBefore);
    if (next === "normal")
        st.gtkCursorBefore = "";
    return { state: st, actions: actions.concat(cursors) };
}

// A wallpaper set while `mode` is on: the user's own in Normal, else the one
// that mode opens next time.
function recordWallpaper(state, mode, path) {
    const st = copyState(state);
    if (mode === "normal")
        st.normalWallpaper = path;
    else
        st.lastWallpaper[mode] = path;
    return st;
}

// The cursor again, for startup with nothing to change and after a
// Hyprland reload: Hyprland doesn't keep a `setcursor` across either.
// gsettings keeps its value, so Normal only needs Hyprland's.
function reapply(defs, mode, now) {
    return cursorActions(mode === "normal" ? null : defs[mode], now, "");
}

// `gsettings get` prints "'Adwaita'\n".
function gsettingsString(text) {
    return str(text).trim().replace(/^'(.*)'$/, "$1");
}
