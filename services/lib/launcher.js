.pragma library

// The launcher's logic: how well a row matches what was typed, the order
// rows are shown in, the "last used" record, and the commands it runs.
// A row is { id, name, extra?: [string] } plus whatever the window needs.
// The record is { id: { count: times opened, last: ms timestamp } }.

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

// Ids in the record, most opened first, then most recently opened.
function usageOrder(history) {
    return Object.keys(history ?? {}).sort((a, b) => history[b].count - history[a].count || history[b].last - history[a].last);
}

// { id: place in usageOrder }, so sorting can compare places.
function usagePlaces(history) {
    const out = {};
    usageOrder(history).forEach((id, i) => out[id] = i);
    return out;
}

// Sort key: a used row's place, unused rows after every used one.
function placeOf(places, id) {
    return Object.prototype.hasOwnProperty.call(places, id) ? places[id] : Infinity;
}

function byPlace(places, a, b) {
    const pa = placeOf(places, a.id);
    const pb = placeOf(places, b.id);
    return pa === pb ? 0 : pa < pb ? -1 : 1;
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

// The most a used row's place adds to its match score: the first in
// usageOrder gets this (enough to beat an unused row whose name starts with
// the text), the next ones less in proportion to their place.
var USAGE_WEIGHT = 250;

// { id: bonus } for every id in the record: the first in usageOrder
// USAGE_WEIGHT, then down in equal steps to USAGE_WEIGHT / n for the last.
function usageBonus(history) {
    const ids = usageOrder(history);
    const out = {};
    ids.forEach((id, i) => out[id] = USAGE_WEIGHT * (ids.length - i) / ids.length);
    return out;
}

// The rows matching `query`, best first: match score plus the usage bonus;
// equal ones by usage order, then by kind (KIND_ORDER), then A-Z. Nothing
// for a blank query.
function rank(rows, query, history) {
    const bonus = usageBonus(history);
    const places = usagePlaces(history);
    return rows.map(row => ({ row: row, match: matchScore(query, row.name, row.extra) }))
        .filter(x => x.match > 0)
        .map(x => ({ row: x.row, score: x.match + (bonus[x.row.id] ?? 0) }))
        .sort((a, b) => b.score - a.score || byPlace(places, a.row, b.row)
            || kindRank(a.row) - kindRank(b.row) || byName(a.row, b.row))
        .map(x => x.row);
}

// The grid with nothing typed: used apps in usage order (most opened, then
// most recent), then the rest A-Z.
function gridOrder(apps, history) {
    const places = usagePlaces(history);
    return apps.slice().sort((a, b) => byPlace(places, a, b) || byName(a, b));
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

// The record as read from disk: entries with a whole count >= 1 and a
// positive time are kept; the first format (just a timestamp) counts as
// opened once; anything that isn't an object counts as empty.
function normalizeHistory(raw) {
    const out = {};
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out;
    const ok = n => typeof n === "number" && isFinite(n);
    for (const id of Object.keys(raw)) {
        const v = raw[id];
        if (ok(v) && v > 0) {
            out[id] = { count: 1, last: v };
        } else if (v && typeof v === "object" && ok(v.count) && ok(v.last) && v.count >= 1 && v.last > 0) {
            out[id] = { count: Math.floor(v.count), last: v.last };
        }
    }
    return out;
}

// The record after `id` was opened at `now`: one more open, and the time.
// The two fixed rows aren't recorded.
function recordUse(history, id, now) {
    if (id === "web" || id === "terminal")
        return history;
    const out = Object.assign({}, history);
    out[id] = { count: (history[id]?.count ?? 0) + 1, last: now };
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

// Why the forms come and go (Choreography.reason): switching between the
// spotlight and the grid is a "swap", not an opening or a closing.
function formReason(from, to) {
    return from !== "" && to !== "" && from !== to ? "swap" : "";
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

// The program a desktop entry runs, as its windows are usually called: the
// file name without a "-bin" ending, skipping `env` and its VAR=value words.
function programName(command) {
    if (!Array.isArray(command))
        return "";
    let i = 0;
    if (command[0] && command[0].split("/").pop() === "env") {
        i = 1;
        while (i < command.length && /^[A-Za-z_][A-Za-z0-9_]*=/.test(command[i]))
            i++;
    }
    const prog = command[i];
    return prog ? prog.split("/").pop().replace(/-bin$/, "") : "";
}
