.pragma library

// The decisions behind the overview (focus view, grid view) and Alt+Tab.
// Pure, so they're tested on their own (tests/tst_overview.qml).
//
// A workspace is { id, monitor, windows } (monitor = its name, windows = a
// count); a window is { address, workspace, monitor }. Special workspaces
// have negative ids and are never shown.

// The id of the empty workspace offered last: one past the highest regular
// workspace in use on ANY monitor, so it can't collide with another screen's.
// A workspace Hyprland has only just made has no monitor yet for a moment
// (it is listed before it's placed): it doesn't count until it has one.
// Otherwise a window moved to the extra one would see that id vanish and
// a new extra appear in between, and the selection would jump.
function extraId(workspaces) {
    let top = 0;
    for (const w of workspaces)
        if (w.monitor && w.id > top)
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

// 1..cols*rows, minus the ones that live on another monitor (one not
// placed yet isn't known to be elsewhere).
function fixedList(workspaces, monitor, cols, rows) {
    const elsewhere = {};
    for (const w of workspaces)
        if (w.monitor && w.monitor !== monitor)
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

// The focus view's stepping: one along its layout's axis (`prev` and
// `next`, the arrows that go back and on), clamped; -1 for an arrow across
// it, which doesn't step at all.
function axisStep(index, count, dir, prev, next) {
    return dir === prev ? stripStep(index, count, -1) : dir === next ? stripStep(index, count, 1) : -1;
}

// Alt+arrow in the overview: the number a new workspace gets, just before
// the selected one (up, or left on a sideways layout) or just after it
// (down / right). 0 for any other direction.
function insertTarget(dir, selected) {
    return dir === "up" || dir === "left" ? selected : dir === "down" || dir === "right" ? selected + 1 : 0;
}

// A workspace's windows in the order they're seen: left to right, then top
// to bottom (x first, then y). The overview steps its picked window
// through this order. Windows at the same spot (monocle stacks every
// window on one rect) go in stacking order (`stackRank`), so the one drawn
// on top comes first and stepping still reaches the rest.
function byPosition(windows, order) {
    return windows.slice()
        .sort((a, b) => a.x - b.x || a.y - b.y || stackRank(a, order) - stackRank(b, order) || (a.address < b.address ? -1 : a.address > b.address ? 1 : 0))
        .map(w => w.address);
}

// Where a window sits in its workspace's stack, 0 on top: the one the
// layout shows (`shown`; monocle hides all but one) above the rest, then
// most recently used first (`order`, addresses).
function stackRank(w, order) {
    const mru = order ?? [];
    const i = mru.indexOf(w.address);
    return (w.shown === false ? mru.length + 1 : 0) + (i < 0 ? mru.length : i);
}

// The horizontal stretch a card shows: the whole monitor, widened to take in
// windows lying off it (the scrolling layout keeps columns left and right of
// the screen), so a card shows every column as one strip, niri-style.
// windows: [{ x, w }] relative to the monitor. { x0, span } in monitor pixels.
function cardSpan(windows, monitorWidth) {
    let lo = 0;
    let hi = monitorWidth;
    for (const w of windows) {
        lo = Math.min(lo, w.x);
        hi = Math.max(hi, w.x + w.w);
    }
    return { x0: lo, span: Math.max(1, hi - lo) };
}

// Inserting a new workspace at id k on `monitor`, for the window being
// moved there. Workspaces are numbers, so the ones from k up shift up by
// one into the first free id f >= k (free = in use on no monitor):
// moves [{ from, to }] highest first, so each lands on a free id. Only this
// monitor's workspaces are shifted; if one in k..f-1 lives elsewhere (or
// has no monitor yet) nothing is done: { ok: false }. `focus` is where
// the workspace showing (`active`) went if it was shifted, else 0, so the
// user can be kept on it.
function insertPlan(workspaces, monitor, k, active) {
    if (!(k >= 1))
        return { ok: false, reason: "no workspace before 1" };
    const where = {};
    for (const w of workspaces)
        if (w.id > 0)
            where[w.id] = w.monitor;
    let f = k;
    while (where[f] !== undefined)
        f++;
    const moves = [];
    for (let id = f - 1; id >= k; id--) {
        if (where[id] !== monitor)
            return { ok: false, reason: "workspace " + id + " is on another monitor" };
        moves.push({ from: id, to: id + 1 });
    }
    return { ok: true, moves: moves, target: k, focus: active >= k && active < f ? active + 1 : 0 };
}

// The picked window one step along `list` (wrapping, or stopping at the
// ends). A pick not in the list starts at the first.
function stepPick(list, address, step, wrap) {
    if (list.length === 0)
        return "";
    const i = list.indexOf(address);
    if (i < 0)
        return list[0];
    return list[wrap ? cycle(i, list.length, step) : Math.max(0, Math.min(list.length - 1, i + step))];
}

// The pick after the list changed: the same window if it's still there,
// else its nearest neighbour from before (the next one, then the one
// before, and so on outwards), else the first.
function keepPick(before, address, after) {
    if (after.indexOf(address) >= 0)
        return address;
    const i = before.indexOf(address);
    for (let d = 1; i >= 0 && d < before.length; d++)
        for (const j of [i + d, i - d])
            if (j >= 0 && j < before.length && after.indexOf(before[j]) >= 0)
                return before[j];
    return after.length > 0 ? after[0] : "";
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

function isSpecial(w) {
    return w.workspace < 0 || String(w.workspaceName ?? "").indexOf("special:") === 0;
}

// Windows Alt+Tab offers, most recently used first; windows never focused
// yet (not in `order`) go last in the order they were given.
// Scope "all" also offers windows in special workspaces, from every monitor
// (a special workspace shows on whichever monitor asks for it). They come
// after the regular ones, so a quick tap never pulls one up, except those of
// `shownSpecial`, the special workspace id shown on this monitor (0: none).
function switcherList(order, windows, monitor, workspace, scope, shownSpecial) {
    const rank = a => {
        const i = order.indexOf(a);
        return i < 0 ? order.length : i;
    };
    const late = w => isSpecial(w) && !(shownSpecial && w.workspace === shownSpecial) ? 1 : 0;
    return windows
        .map((w, i) => ({ w: w, i: i }))
        .filter(e => isSpecial(e.w)
            ? scope !== "workspace"
            : e.w.monitor === monitor && (scope !== "workspace" || e.w.workspace === workspace))
        .sort((a, b) => late(a.w) - late(b.w) || rank(a.w.address) - rank(b.w.address) || a.i - b.i)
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
