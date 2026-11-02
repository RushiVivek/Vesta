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

// The most a used row's place in the record adds to its match score: the
// most recent gets this (enough to beat an unused row whose name starts
// with the text), the next ones less in proportion to their place.
var RECENCY_WEIGHT = 250;

// { id: bonus } for every id in the record: the most recent RECENCY_WEIGHT,
// then down in equal steps to RECENCY_WEIGHT / n for the least recent.
function recencyBonus(history) {
    const ids = Object.keys(history ?? {}).sort((a, b) => history[b] - history[a]);
    const out = {};
    ids.forEach((id, i) => out[id] = RECENCY_WEIGHT * (ids.length - i) / ids.length);
    return out;
}

// The rows matching `query`, best first: match score plus the recency
// bonus; equal ones by last use, then by kind (KIND_ORDER), then A-Z.
// Nothing for a blank query.
function rank(rows, query, history) {
    const bonus = recencyBonus(history);
    return rows.map(row => ({ row: row, match: matchScore(query, row.name, row.extra) }))
        .filter(x => x.match > 0)
        .map(x => ({ row: x.row, score: x.match + (bonus[x.row.id] ?? 0) }))
        .sort((a, b) => b.score - a.score || lastUse(history, b.row.id) - lastUse(history, a.row.id)
            || kindRank(a.row) - kindRank(b.row) || byName(a.row, b.row))
        .map(x => x.row);
}

// The grid with nothing typed: used apps, most recent first, then the rest A-Z.
function gridOrder(apps, history) {
    return apps.slice().sort((a, b) => lastUse(history, b.id) - lastUse(history, a.id) || byName(a, b));
}

// The record from the file's text. Unreadable JSON (a hand edit mid-way, a
// typo) keeps `previous`, so one slip never wipes the history; an empty
// file is a deliberate reset.
function parseHistory(text, previous) {
    if (String(text ?? "").trim() === "")
        return {};
    try {
        return normalizeHistory(JSON.parse(text));
    } catch (e) {
        return previous;
    }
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

// How long to wait for a Vesta panel to go once closed. A layer surface
// that held the keyboard and goes while the launcher holds it makes Hyprland
// hand the keyboard to the window underneath, so the launcher shows only
// once such a panel is gone. Panels linger 300 ms; the overview 280 ms /
// motion speed (0.5-2); plus a margin.
function settleMs(speed) {
    const s = Number(speed);
    const k = isFinite(s) ? Math.max(0.5, Math.min(2, s)) : 1;
    return Math.max(300, Math.ceil(280 / k)) + 20;
}

// Whether to wait before showing: another panel is open, or closed so
// recently that it's still fading out.
function mustWait(anyOpen, lastClosedAt, now, settle) {
    return anyOpen || now - lastClosedAt < settle;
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
// A newline, not ";", before the exec, so a trailing "&" or a "#" comment
// in the text can't break or swallow it.
function shellInTerminal(text) {
    return ["sh", "-c", text + "\nexec \"${SHELL:-sh}\""];
}

// The VESTA_LAUNCH_COMMAND test hook with the command line appended, each
// argument passed as its own word ("$@"), so nothing in it is run by a shell.
function hookArgv(hook, argv) {
    return ["sh", "-c", hook + " \"$@\"", "vesta-launch"].concat(argv);
}
