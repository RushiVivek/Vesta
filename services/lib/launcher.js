.pragma library

// The launcher's logic: how well a row matches what was typed, the order
// rows are shown in, the "last used" record, and the commands it runs.
// A row is { id, name, extra?: [string] } plus whatever the window needs.
// The record is { id: ms timestamp of last use }.

// How well `query` matches a row: 0 is no match, higher is better.
// Name starts with it > a word of the name does > name contains it > a
// generic name or keyword has it > its letters appear in order in the name.
function matchScore(query, name, extra) {
    const q = String(query ?? "").trim().toLowerCase();
    if (q === "")
        return 0;
    const n = String(name ?? "").toLowerCase();
    if (n.startsWith(q))
        return 400;
    if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
        return 300;
    if (n.includes(q))
        return 200;
    if ((extra ?? []).some(e => String(e ?? "").toLowerCase().includes(q)))
        return 100;
    let at = 0;
    for (const c of n) {
        if (c === q[at])
            at++;
        if (at === q.length)
            return 50;
    }
    return 0;
}

function lastUse(history, id) {
    return history && Object.prototype.hasOwnProperty.call(history, id) ? history[id] : 0;
}

function byName(a, b) {
    return String(a.name).toLowerCase().localeCompare(String(b.name).toLowerCase());
}

// On a tie (same match, same last use): apps, then toggles (flip in place),
// Vesta commands, Settings pages, and app actions last (an action shares its
// app's id, so it always ties with it).
var KIND_ORDER = ["App", "Toggle", "Vesta", "Settings", "Action"];

function kindRank(row) {
    const i = KIND_ORDER.indexOf(row.kind);
    return i === -1 ? KIND_ORDER.length : i;
}

// The rows matching `query`, best match first; equal matches by last use,
// then by kind (KIND_ORDER), then A-Z. Nothing for a blank query.
function rank(rows, query, history) {
    return rows.map(row => ({ row: row, score: matchScore(query, row.name, row.extra) }))
        .filter(x => x.score > 0)
        .sort((a, b) => b.score - a.score || lastUse(history, b.row.id) - lastUse(history, a.row.id)
            || kindRank(a.row) - kindRank(b.row) || byName(a.row, b.row))
        .map(x => x.row);
}

// The grid with nothing typed: used apps, most recent first, then the rest A-Z.
function gridOrder(apps, history) {
    return apps.slice().sort((a, b) => lastUse(history, b.id) - lastUse(history, a.id) || byName(a, b));
}

// The record as read from disk: only ids with a positive number are kept;
// anything that isn't an object counts as empty.
function normalizeHistory(raw) {
    const out = {};
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out;
    for (const id of Object.keys(raw)) {
        const t = raw[id];
        if (typeof t === "number" && isFinite(t) && t > 0)
            out[id] = t;
    }
    return out;
}

// The record after `id` was used at `now`. The two fixed rows aren't recorded.
function recordUse(history, id, now) {
    if (id === "web" || id === "terminal")
        return history;
    const out = Object.assign({}, history);
    out[id] = now;
    return out;
}

function searchUrl(text) {
    return "https://www.google.com/search?q=" + encodeURIComponent(text);
}

// Which form is open after the key for `asked` is pressed while `current`
// is ("" = closed): the same key closes it, the other one switches.
function nextView(current, asked) {
    return current === asked ? "" : asked;
}

// How long a Vesta window takes to go once closed (Linger's 300 ms, plus a
// margin). A layer surface that goes while the launcher holds the keyboard
// makes Hyprland hand the keyboard back to the window underneath, so the
// launcher shows only once such a panel is gone.
var SETTLE_MS = 320;

// Whether to wait before showing: another panel is open, or closed so
// recently that it's still fading out.
function mustWait(anyOpen, lastClosedAt, now) {
    return anyOpen || now - lastClosedAt < SETTLE_MS;
}

// The two rows always at the end once something is typed.
function fixedRows(text) {
    const t = String(text ?? "").trim();
    if (t === "")
        return [];
    return [
        { id: "web", kind: "Web", name: "Search Google for '" + t + "'" },
        { id: "terminal", kind: "Terminal", name: "Run '" + t + "' in terminal" }
    ];
}

// `argv` run inside `terminal`: xdg-terminal-exec takes the command as is,
// other terminals after -e.
function terminalArgv(terminal, argv) {
    return terminal === "xdg-terminal-exec" ? [terminal].concat(argv) : [terminal, "-e"].concat(argv);
}

// Typed text run as a shell command; the terminal then stays at a shell so
// its output can be read. The text stays one argument, never re-quoted.
function shellInTerminal(text) {
    return ["sh", "-c", text + "; exec \"${SHELL:-sh}\""];
}
