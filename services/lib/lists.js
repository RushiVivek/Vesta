.pragma library

// Parsers for the lists Settings offers to pick from (tests/tst_lists.qml).

// Keyboard layouts from xkb's evdev.lst: the rows under "! layout", each
// "  id  Name".
function xkbLayouts(text) {
    const out = [];
    let inLayouts = false;
    for (const line of String(text).split("\n")) {
        if (line.startsWith("!")) {
            inLayouts = line.trim() === "! layout";
            continue;
        }
        if (!inLayouts)
            continue;
        const m = /^\s+(\S+)\s+(.+?)\s*$/.exec(line);
        if (m)
            out.push({ id: m[1], name: m[2] });
    }
    return out;
}

// Themes from `darwan list`: indented rows "id  Name  [light · dark]";
// the unindented headings are skipped. The name ends at the next run of
// two or more spaces.
function darwanThemes(text) {
    const out = [];
    for (const line of String(text).split("\n")) {
        // An "L" (lock theme) and/or "S" (login theme) may come before the id.
        const m = /^\s+(?:[LS]{1,2}\s+)?(\S+)\s{2,}(\S.*?)(?:\s{2,}.*)?$/.exec(line);
        if (m)
            out.push({ id: m[1], name: m[2] });
    }
    return out;
}
