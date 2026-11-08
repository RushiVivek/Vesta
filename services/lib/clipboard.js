.pragma library

// The clipboard history's pure parts: reading `cliphist list`, filtering
// it, and which paste key a window wants (terminals use Ctrl+Shift+V).

// Window classes of terminals, lower case.
var TERMINALS = ["kitty", "alacritty", "foot", "footclient", "org.wezfurlong.wezterm", "com.mitchellh.ghostty",
    "org.kde.konsole", "konsole", "gnome-terminal-server", "org.gnome.console", "org.gnome.ptyxis", "xterm",
    "urxvt", "st", "st-256color", "com.gexperts.tilix", "terminator", "rio", "wezterm"];

// The two watchers: every copy into cliphist, and copies kept alive after
// their app closes. setpriv ends each one when the shell goes, however it
// goes, so restarts never leave extra copies running. Only one program may
// keep copies alive: two of them (wl-clip-persist and cursor-clip, say)
// fight over every copy, the clipboard stops working and the shell locks up.
var WATCHERS = [
    ["setpriv", "--pdeathsig", "TERM", "--", "wl-paste", "--watch", "cliphist", "store"],
    ["setpriv", "--pdeathsig", "TERM", "--", "wl-clip-persist", "--clipboard", "regular"]
];

// `cliphist list` output → [{ id, line, text, image }], newest first as
// cliphist gives it. `line` is the whole line (cliphist delete wants it);
// `image` is { size, type, w, h } for pictures, else null. Lines without a
// numeric id are skipped.
function parseList(out) {
    const items = [];
    for (const line of out.split("\n")) {
        const tab = line.indexOf("\t");
        if (tab < 1)
            continue;
        const id = line.slice(0, tab);
        if (!/^\d+$/.test(id))
            continue;
        const text = line.slice(tab + 1);
        const m = /^\[\[ binary data (\d+(?:\.\d+)? \w+) (\w+) (\d+)x(\d+) \]\]$/.exec(text);
        items.push({
            id: id,
            line: line,
            text: text,
            image: m ? { size: m[1], type: m[2], w: parseInt(m[3]), h: parseInt(m[4]) } : null
        });
    }
    return items;
}

// The items whose text holds `query` (any case); "image" also finds the
// pictures. "" = all of them.
function filter(items, query) {
    const q = query.trim().toLowerCase();
    if (q === "")
        return items;
    return items.filter(i => i.image ? "image".indexOf(q) !== -1 || i.image.type.indexOf(q) !== -1
        : i.text.toLowerCase().indexOf(q) !== -1);
}

function isTerminal(appClass) {
    return TERMINALS.indexOf(appClass.toLowerCase()) !== -1;
}

// The command that presses paste in window `address`: Ctrl+V, or
// Ctrl+Shift+V in a terminal. Hyprland sends it straight to that window,
// as the real keyboard's key (a virtual keyboard like wtype's has its own
// layout, so Hyprland's binds can read its "V" as another key). [] for an
// address that isn't one.
function pasteCommand(appClass, address) {
    if (!/^0x[0-9a-fA-F]+$/.test(address))
        return [];
    const mods = isTerminal(appClass) ? "CTRL SHIFT" : "CTRL";
    return ["hyprctl", "eval", 'hl.dispatch(hl.dsp.send_shortcut({ mods = "' + mods + '", key = "V", window = "address:' + address + '" }))'];
}

// The window to paste into: the one you came from, if it's still open.
function pasteTarget(prev, live) {
    return prev !== "" && live.indexOf(prev) !== -1 ? prev : "";
}

// Where a picture's thumbnail is decoded to ("" for text).
function thumbPath(cacheDir, item) {
    return item.image ? cacheDir + "/" + item.id + "." + item.image.type : "";
}
