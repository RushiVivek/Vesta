.pragma library

// The decisions behind the overview (focus view, grid view) and Alt+Tab.
// Pure, so they're tested on their own (tests/tst_overview.qml).
//
// A workspace is { id, monitor, windows } (monitor = its name, windows = a
// count); a window is { address, workspace, monitor }. Special workspaces
// have negative ids and are never shown.

// The id of the empty workspace offered last: one past the highest regular
// workspace in use on ANY monitor, so it can't collide with another screen's.
function extraId(workspaces) {
    let top = 0;
    for (const w of workspaces)
        if (w.id > top)
            top = w.id;
    return top + 1;
}

function ascending(a, b) {
    return a - b;
}

// Every regular workspace of this monitor, then the extra one.
function focusList(workspaces, monitor) {
    const ids = workspaces.filter(w => w.monitor === monitor && w.id > 0).map(w => w.id).sort(ascending);
    ids.push(extraId(workspaces));
    return ids;
}

// Occupied workspaces of this monitor plus the one you're on (even if empty),
// then the extra one.
function autoList(workspaces, monitor, current) {
    const ids = workspaces.filter(w => w.monitor === monitor && w.id > 0 && w.windows > 0).map(w => w.id);
    if (current > 0 && ids.indexOf(current) < 0)
        ids.push(current);
    ids.sort(ascending);
    const extra = extraId(workspaces);
    if (ids.indexOf(extra) < 0)
        ids.push(extra);
    return ids;
}

// 1..cols*rows, minus the ones that live on another monitor.
function fixedList(workspaces, monitor, cols, rows) {
    const elsewhere = {};
    for (const w of workspaces)
        if (w.monitor !== monitor)
            elsewhere[w.id] = true;
    const ids = [];
    for (let i = 1; i <= cols * rows; i++)
        if (!elsewhere[i])
            ids.push(i);
    return ids;
}

// The Auto grid's shape: small counts stay compact, then it grows downwards.
function gridShape(count) {
    if (count <= 4)
        return { cols: 2, rows: 2 };
    if (count <= 6)
        return { cols: 3, rows: 2 };
    if (count <= 9)
        return { cols: 3, rows: 3 };
    return { cols: 3, rows: Math.ceil(count / 3) };
}

// Arrow-key movement in the grid; edges and the empty cells of a short last
// row keep you where you are.
function gridStep(index, count, cols, dir) {
    let next = index;
    if (dir === "left" && index % cols > 0)
        next = index - 1;
    else if (dir === "right" && index % cols < cols - 1)
        next = index + 1;
    else if (dir === "up")
        next = index - cols;
    else if (dir === "down")
        next = index + cols;
    return next >= 0 && next < count ? next : index;
}

// Scrolling through the focus strip: clamped, no wrap.
function stripStep(index, count, step) {
    return Math.max(0, Math.min(count - 1, index + step));
}

// Most-recently-used order of window addresses.
function touch(order, address) {
    return [address].concat(order.filter(a => a !== address));
}

function prune(order, alive) {
    return order.filter(a => alive.indexOf(a) >= 0);
}

// Fills in the order from Hyprland's focus history (`hyprctl clients -j`,
// focusHistoryID 0 = most recent), so Alt+Tab right after the shell starts
// still has a previous window. What `order` already holds came from focus
// events since then, so it is newer and stays in front.
function withHistory(order, clients) {
    const known = clients
        .filter(c => typeof c.focusHistoryID === "number" && c.focusHistoryID >= 0 && c.address)
        .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
        .map(c => c.address);
    return order.concat(known.filter(a => order.indexOf(a) < 0));
}

// Windows Alt+Tab offers, most recently used first; windows never focused
// yet (not in `order`) go last in the order they were given.
function switcherList(order, windows, monitor, workspace, scope) {
    const rank = a => {
        const i = order.indexOf(a);
        return i < 0 ? order.length : i;
    };
    return windows
        .map((w, i) => ({ w: w, i: i }))
        .filter(e => e.w.monitor === monitor && e.w.workspace > 0 && (scope !== "workspace" || e.w.workspace === workspace))
        .sort((a, b) => rank(a.w.address) - rank(b.w.address) || a.i - b.i)
        .map(e => e.w.address);
}

// Alt+Tab's list after windows closed: the gone ones leave, the pick stays
// on the same window, or on the same place (clamped) if that one went.
function prunePick(list, index, alive) {
    const next = prune(list, alive);
    let i = next.indexOf(list[index]);
    if (i < 0)
        i = Math.min(index, next.length - 1);
    return { list: next, index: Math.max(0, i) };
}

// A quick tap goes to the previous window, which is second in the list.
function firstPick(list) {
    return list.length > 1 ? 1 : 0;
}

function cycle(index, count, step) {
    if (count <= 0)
        return 0;
    return ((index + step) % count + count) % count;
}

function clampInt(v, lo, hi, fallback) {
    if (typeof v !== "number" || !isFinite(v))
        return fallback;
    return Math.max(lo, Math.min(hi, Math.round(v)));
}

// The overview's settings with anything odd replaced by its default.
function normalize(raw) {
    const r = raw && typeof raw === "object" ? raw : {};
    return {
        gridMode: r.gridMode === "fixed" ? "fixed" : "auto",
        gridCols: clampInt(r.gridCols, 1, 6, 3),
        gridRows: clampInt(r.gridRows, 1, 4, 2),
        altTabScope: r.altTabScope === "workspace" ? "workspace" : "all"
    };
}
