.pragma library
.import "sysstats.js" as S

// The system monitor's process logic (services/Processes.qml and the Apps
// page): reading /proc/<pid>/stat lines, CPU shares between two reads,
// grouping processes under the app whose window they belong to, sorting,
// search, keeping the selection on the same item, and what a kill targets.
// Proc = { pid, ppid, name, state, threads, startTicks, ticks, rssKb }.

// One /proc/<pid>/stat line, or null. The name sits in parentheses and may
// itself hold spaces and ")", so the fields start after the LAST ")".
function parseStat(line) {
    const m = String(line ?? "").match(/^(\d+) \((.*)\) (.*)$/);
    if (!m)
        return null;
    const f = m[3].trim().split(/\s+/);
    if (f.length < 22)
        return null;
    // f[0] is field 3 of the kernel's numbering, so field n is f[n - 3].
    const ppid = Number(f[1]), ut = Number(f[11]), st = Number(f[12]), threads = Number(f[17]), start = Number(f[19]), rss = Number(f[21]);
    if (![ppid, ut, st, threads, start, rss].every(isFinite))
        return null;
    return { pid: Number(m[1]), ppid: ppid, name: m[2], state: f[0], threads: threads, startTicks: start, ticks: ut + st, rssKb: rss * 4 };
}

// /proc/stat's `cpu ` line, then one stat line per process.
function parseTable(text) {
    const lines = String(text ?? "").split("\n");
    const sample = S.cpuSample(lines[0] ?? "");
    const procs = [];
    for (let i = 1; i < lines.length; i++) {
        const p = parseStat(lines[i]);
        if (p)
            procs.push(p);
    }
    return { total: sample ? sample.total : 0, procs: procs };
}

// { pid: share of the whole machine, 0..1 } between two tables. A pid new
// since the last read (or reused, ticks going backwards) reads 0; {} when
// nothing can be said yet.
function cpuShares(prev, cur) {
    if (!prev || !cur)
        return {};
    const dt = cur.total - prev.total;
    if (!(dt > 0))
        return {};
    const before = {};
    for (const p of prev.procs)
        before[p.pid] = p.ticks;
    const out = {};
    for (const p of cur.procs) {
        const share = p.pid in before ? (p.ticks - before[p.pid]) / dt : 0;
        out[p.pid] = Math.max(0, Math.min(1, share));
    }
    return out;
}

function isProtected(proc, selfPid) {
    return proc.pid === selfPid || proc.name === "Hyprland";
}

// Groups for the Apps page. Each process belongs to its nearest ancestor
// (itself included) that owns a window: those make one group per window
// class ("app:<class>"); everything else is grouped by its own name
// ("bg:<name>"). cpu is -1 while shares is {}.
function group(procs, windows, shares, selfPid) {
    const byPid = {};
    for (const p of procs)
        byPid[p.pid] = p;
    const classOf = {};
    for (const w of windows)
        if (w.pid in byPid)
            classOf[w.pid] = w.appClass;

    // pid → owning window pid, or 0.
    const owner = {};
    function ownerOf(pid) {
        const seen = [];
        let at = pid, found = 0;
        while (at > 1 && byPid[at] && seen.indexOf(at) === -1) {
            if (at in owner) {
                found = owner[at];
                break;
            }
            if (at in classOf) {
                found = at;
                break;
            }
            seen.push(at);
            at = byPid[at].ppid;
        }
        for (const s of seen)
            owner[s] = found;
        return found;
    }

    const known = Object.keys(shares).length > 0;
    const groups = [];
    const index = {};
    for (const p of procs) {
        const win = ownerOf(p.pid);
        const app = win !== 0;
        const key = app ? "app:" + classOf[win] : "bg:" + p.name;
        let g = index[key];
        if (!g) {
            g = { key: key, section: app ? "apps" : "background", appClass: app ? classOf[win] : "",
                  name: app ? classOf[win] : p.name, roots: [], procs: [], cpu: known ? 0 : -1, ramKb: 0, protected: true };
            index[key] = g;
            groups.push(g);
        }
        const cpu = known ? (shares[p.pid] ?? 0) : -1;
        const prot = isProtected(p, selfPid);
        g.procs.push(Object.assign({}, p, { cpu: cpu, protected: prot }));
        if (app && p.pid === win)
            g.roots.push(p.pid);
        if (known)
            g.cpu += cpu;
        g.ramKb += p.rssKb;
        g.protected = g.protected && prot;
    }
    return groups;
}

function sortValue(x, by) {
    if (by === "cpu")
        return x.cpu;
    if (by === "ram")
        return x.ramKb ?? x.rssKb;
    return String(x.name).toLowerCase();
}

// Ties fall back to name A–Z, then pid.
function compareBy(by, desc) {
    return (a, b) => {
        const va = sortValue(a, by), vb = sortValue(b, by);
        if (va !== vb)
            return (va < vb ? -1 : 1) * (desc ? -1 : 1);
        const na = String(a.name).toLowerCase(), nb = String(b.name).toLowerCase();
        if (na !== nb)
            return na < nb ? -1 : 1;
        return (a.pid ?? 0) - (b.pid ?? 0);
    };
}

function sortGroups(groups, by, desc) {
    const cmp = compareBy(by, desc);
    return groups.map(g => Object.assign({}, g, { procs: g.procs.slice().sort(cmp) })).sort(cmp);
}

// A click on a column header: the same column flips, a new one starts
// heaviest first (name: A–Z).
function nextSort(by, desc, clicked) {
    if (clicked === by)
        return { by: by, desc: !desc };
    return { by: clicked, desc: clicked !== "name" };
}

// Matches the group name, a process name, or a pid exactly. A group kept
// only for a matching process is marked matchedChild (shown expanded).
function normQuery(query) {
    return String(query ?? "").trim().toLowerCase();
}
function procMatches(p, q) {
    return String(p.name).toLowerCase().indexOf(q) !== -1 || String(p.pid) === q;
}
function groupMatches(g, q) {
    return String(g.name).toLowerCase().indexOf(q) !== -1;
}

function filterGroups(groups, query) {
    const q = normQuery(query);
    if (q === "")
        return groups;
    const out = [];
    for (const g of groups) {
        const own = groupMatches(g, q);
        const child = g.procs.some(p => procMatches(p, q));
        if (own || child)
            out.push(Object.assign({}, g, { matchedChild: !own && child }));
    }
    return out;
}

// What a new search selects: the first row that itself matches, so a
// process rather than the group shown only because of it (Delete on that
// group would close the whole app). "" for a blank search or no match.
function firstMatch(rows, query) {
    const q = normQuery(query);
    if (q === "")
        return "";
    for (const r of rows) {
        if (r.type === "group" && groupMatches(r.group, q))
            return r.key;
        if (r.type === "proc" && procMatches(r.proc, q))
            return r.key;
    }
    return "";
}

// The list the page shows: section headers (only for non-empty sections,
// Apps first), group rows, and the process rows of open groups.
function flatten(groups, expanded, query) {
    const rows = [];
    for (const section of ["apps", "background"]) {
        const inSection = groups.filter(g => g.section === section);
        if (inSection.length === 0)
            continue;
        rows.push({ type: "section", section: section });
        for (const g of inSection) {
            rows.push({ type: "group", key: g.key, group: g });
            if (expanded[g.key] || g.matchedChild)
                for (const p of g.procs)
                    rows.push({ type: "proc", key: "pid:" + p.pid, parent: g.key, proc: p });
        }
    }
    return rows;
}

// The selection after the list changed: the same item if it's still there,
// otherwise whatever now sits where it was (never jumping elsewhere).
function selectAfterRefresh(oldRows, newRows, selectedKey) {
    if (!selectedKey)
        return "";
    if (newRows.some(r => r.type !== "section" && r.key === selectedKey))
        return selectedKey;
    if (newRows.length === 0)
        return "";
    const at = Math.max(0, Math.min(oldRows.findIndex(r => r.key === selectedKey), newRows.length - 1));
    for (let i = at; i < newRows.length; i++)
        if (newRows[i].type !== "section")
            return newRows[i].key;
    for (let i = at - 1; i >= 0; i--)
        if (newRows[i].type !== "section")
            return newRows[i].key;
    return "";
}

// Moves the selection by delta among selectable rows, stopping at the ends.
function step(rows, selectedKey, delta) {
    const keys = rows.filter(r => r.type !== "section").map(r => r.key);
    if (keys.length === 0)
        return "";
    const at = keys.indexOf(selectedKey);
    if (at === -1)
        return keys[0];
    return keys[Math.max(0, Math.min(at + delta, keys.length - 1))];
}

// Pids a kill sends to. Close on an app asks its window owners (they shut
// their own children down); close on a background group, and force kill,
// hit every process. On a process row, just that one. Never protected ones.
function killTargets(group, proc, force) {
    let targets;
    if (proc)
        targets = [proc];
    else if (force || group.section !== "apps")
        targets = group.procs;
    else
        targets = group.procs.filter(p => group.roots.indexOf(p.pid) !== -1);
    return targets.filter(p => !p.protected).map(p => p.pid);
}

// The process the details strip describes: the row's own process, or for a
// group its first window owner, else the one started first.
function detailProc(group, proc) {
    if (proc)
        return proc;
    if (!group || group.procs.length === 0)
        return null;
    const root = group.procs.find(p => group.roots.indexOf(p.pid) !== -1);
    return root ?? group.procs.reduce((a, b) => b.startTicks < a.startTicks ? b : a);
}

// Seconds a process has run: from its start (clock ticks since boot) to
// now (seconds since boot); -1 when unknown.
function runningFor(startTicks, uptime, hz) {
    if (!(hz > 0) || !(uptime > 0) || !isFinite(startTicks))
        return -1;
    return Math.max(0, uptime - startTicks / hz);
}

const stateNames = { R: "Running", S: "Sleeping", D: "Waiting on disk", Z: "Zombie", T: "Stopped", t: "Traced", I: "Idle" };

// /proc's one-letter state as a word.
function stateName(s) {
    return stateNames[s] ?? String(s ?? "");
}

// kill's argv (never a shell string), or null when there's nothing to kill.
function killArgv(pids, force) {
    if (!pids || pids.length === 0)
        return null;
    return ["kill", force ? "-KILL" : "-TERM", "--"].concat(pids.map(p => String(p)));
}

// A close request that hasn't worked after 3 s.
function stillRunning(askedAt, now, present) {
    return present && now - askedAt >= 3000;
}
