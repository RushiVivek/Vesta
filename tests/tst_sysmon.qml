import QtQuick
import QtTest
import "../services/lib/sysmon.js" as M

// Process table parsing, grouping by app, sorting, search, selection and
// kill targets for the system monitor (services/lib/sysmon.js).
TestCase {
    name: "Sysmon"

    function stat(pid, name, ppid, ut, st, rss) {
        // 52 fields like the kernel's: pid (comm) state ppid ... utime(14) stime(15) ... rss(24)
        const f = ["S", ppid];
        while (f.length < 11) f.push(0);
        f.push(ut, st);
        while (f.length < 21) f.push(0);
        f.push(rss);
        while (f.length < 50) f.push(0);
        return pid + " (" + name + ") " + f.join(" ");
    }

    function test_parseStat() {
        compare(M.parseStat(stat(42, "zen", 1, 100, 50, 1000)), { pid: 42, ppid: 1, name: "zen", state: "S", threads: 0, startTicks: 0, ticks: 150, rssKb: 4000 });
        compare(M.parseStat("garbage"), null);
        compare(M.parseStat(""), null);
    }

    function test_parseStatOddNames() {
        compare(M.parseStat(stat(7, "Isolated Web Co", 6, 1, 1, 1)).name, "Isolated Web Co");
        compare(M.parseStat(stat(8, "a) (b", 6, 1, 1, 1)).name, "a) (b");
        compare(M.parseStat(stat(8, "a) (b", 6, 1, 1, 1)).ppid, 6);
    }

    function test_parseStatThreadsAndStart() {
        // num_threads is field 20, starttime field 22.
        const f = stat(9, "x", 1, 0, 0, 0).split(" ");
        f[19] = "7";
        f[21] = "12345";
        const p = M.parseStat(f.join(" "));
        compare(p.threads, 7);
        compare(p.startTicks, 12345);
    }

    function test_detailProc() {
        const a = { pid: 5, startTicks: 50 }, b = { pid: 3, startTicks: 10 }, c = { pid: 9, startTicks: 90 };
        compare(M.detailProc({ roots: [9], procs: [a, b, c] }, null).pid, 9);
        compare(M.detailProc({ roots: [], procs: [a, b, c] }, null).pid, 3);
        compare(M.detailProc({ roots: [], procs: [a] }, b).pid, 3);
        compare(M.detailProc({ roots: [], procs: [] }, null), null);
    }

    function test_runningFor() {
        compare(M.runningFor(1000, 100, 100), 90);
        compare(M.runningFor(20000, 100, 100), 0);
        compare(M.runningFor(1000, 100, 0), -1);
        compare(M.stateName("S"), "Sleeping");
        compare(M.stateName("X"), "X");
    }

    function test_parseTable() {
        const t = M.parseTable("cpu  10 0 10 70 10 0 0 0 0 0\n" + stat(1, "a", 0, 5, 5, 1) + "\njunk\n");
        compare(t.total, 100);
        compare(t.procs.length, 1);
    }

    function test_cpuShares() {
        const a = { total: 1000, procs: [{ pid: 1, ticks: 100 }, { pid: 2, ticks: 0 }] };
        const b = { total: 1100, procs: [{ pid: 1, ticks: 150 }, { pid: 3, ticks: 999 }] };
        compare(M.cpuShares(a, b), { 1: 0.5, 3: 0 });
        compare(M.cpuShares(null, b), {});
    }

    function test_cpuSharesClamp() {
        const a = { total: 1000, procs: [{ pid: 1, ticks: 500 }] };
        compare(M.cpuShares(a, { total: 1100, procs: [{ pid: 1, ticks: 10 }] }), { 1: 0 });     // pid reused
        compare(M.cpuShares(a, { total: 1100, procs: [{ pid: 1, ticks: 900 }] }), { 1: 1 });    // capped
        compare(M.cpuShares(a, { total: 1000, procs: [{ pid: 1, ticks: 600 }] }), {});          // no time passed
    }

    function procs() {
        return [
            { pid: 10, ppid: 1, name: "zen", ticks: 0, rssKb: 100 },
            { pid: 11, ppid: 10, name: "Isolated Web Co", ticks: 0, rssKb: 300 },
            { pid: 20, ppid: 1, name: "kitty", ticks: 0, rssKb: 50 },
            { pid: 21, ppid: 20, name: "zsh", ticks: 0, rssKb: 5 },
            { pid: 30, ppid: 1, name: "kitty", ticks: 0, rssKb: 40 },
            { pid: 40, ppid: 1, name: "steam", ticks: 0, rssKb: 200 },
            { pid: 41, ppid: 40, name: "game", ticks: 0, rssKb: 900 },
            { pid: 50, ppid: 1, name: "pipewire", ticks: 0, rssKb: 10 },
            { pid: 51, ppid: 1, name: "pipewire", ticks: 0, rssKb: 12 },
            { pid: 60, ppid: 1, name: "Hyprland", ticks: 0, rssKb: 70 },
            { pid: 70, ppid: 1, name: "qs", ticks: 0, rssKb: 300 },
            { pid: 80, ppid: 81, name: "loop", ticks: 0, rssKb: 1 },
            { pid: 81, ppid: 80, name: "loop", ticks: 0, rssKb: 1 }
        ];
    }

    function wins() {
        return [{ pid: 10, appClass: "zen" }, { pid: 20, appClass: "kitty" }, { pid: 30, appClass: "kitty" },
            { pid: 40, appClass: "steam" }, { pid: 41, appClass: "game" }, { pid: 999, appClass: "gone" }];
    }

    function byKey(gs, k) {
        return gs.find(g => g.key === k);
    }

    function test_groupByWindowAncestor() {
        const gs = M.group(procs(), wins(), { 10: 0.1, 11: 0.2 }, 70);
        compare(byKey(gs, "app:zen").procs.map(p => p.pid).sort(), [10, 11]);
        compare(byKey(gs, "app:zen").ramKb, 400);
        fuzzyCompare(byKey(gs, "app:zen").cpu, 0.3, 1e-9);
        compare(byKey(gs, "app:kitty").roots.sort(), [20, 30]);
        compare(byKey(gs, "app:kitty").procs.length, 3);
        compare(byKey(gs, "app:game").procs.map(p => p.pid), [41]);    // own window: own row
        compare(byKey(gs, "app:steam").procs.map(p => p.pid), [40]);
        compare(byKey(gs, "bg:pipewire").procs.length, 2);
        compare(byKey(gs, "bg:pipewire").section, "background");
        compare(byKey(gs, "app:gone"), undefined);                      // window pid not listed
        compare(byKey(gs, "bg:loop").procs.length, 2);                  // ppid cycle doesn't hang
        compare(byKey(gs, "app:zen").cpu >= 0, true);
        compare(M.group(procs(), wins(), {}, 70)[0].cpu, -1);
    }

    function test_protected() {
        const gs = M.group(procs(), wins(), {}, 70);
        compare(byKey(gs, "bg:Hyprland").protected, true);
        compare(byKey(gs, "bg:qs").protected, true);
        compare(byKey(gs, "app:zen").protected, false);
    }

    function test_killTargets() {
        const gs = M.group(procs(), wins(), {}, 70);
        compare(M.killTargets(byKey(gs, "app:kitty"), null, false).sort(), [20, 30]);
        compare(M.killTargets(byKey(gs, "app:kitty"), null, true).sort(), [20, 21, 30]);
        compare(M.killTargets(byKey(gs, "bg:pipewire"), null, false).sort(), [50, 51]);
        const zsh = byKey(gs, "app:kitty").procs.find(p => p.pid === 21);
        compare(M.killTargets(byKey(gs, "app:kitty"), zsh, true), [21]);
    }

    function test_killTargetsSkipProtected() {
        const ps = procs().concat([{ pid: 71, ppid: 1, name: "qs", ticks: 0, rssKb: 1 }]);
        const gs = M.group(ps, wins(), {}, 70);
        compare(M.killTargets(byKey(gs, "bg:qs"), null, true), [71]);
        compare(M.killTargets(byKey(gs, "bg:Hyprland"), null, true), []);
    }

    function test_killArgv() {
        compare(M.killArgv([3, 4], false), ["kill", "-TERM", "--", "3", "4"]);
        compare(M.killArgv([3], true), ["kill", "-KILL", "--", "3"]);
    }

    function test_killArgvEmpty() {
        compare(M.killArgv([], true), null);
    }

    function test_sortAndNextSort() {
        const gs = [{ name: "b", cpu: 0.1, ramKb: 9, procs: [] }, { name: "a", cpu: 0.5, ramKb: 1, procs: [] }, { name: "c", cpu: 0.1, ramKb: 5, procs: [] }];
        compare(M.sortGroups(gs, "cpu", true).map(g => g.name), ["a", "b", "c"]);
        compare(M.sortGroups(gs, "ram", true).map(g => g.name), ["b", "c", "a"]);
        compare(M.sortGroups(gs, "name", false).map(g => g.name), ["a", "b", "c"]);
        compare(M.nextSort("cpu", true, "cpu"), { by: "cpu", desc: false });
        compare(M.nextSort("cpu", true, "ram"), { by: "ram", desc: true });
        compare(M.nextSort("cpu", true, "name"), { by: "name", desc: false });
    }

    function test_filterAndFlatten() {
        const gs = M.group(procs(), wins(), {}, 70);
        const f = M.filterGroups(gs, "zsh");
        compare(f.map(g => g.key), ["app:kitty"]);
        compare(f[0].matchedChild, true);
        compare(M.filterGroups(gs, "51").map(g => g.key), ["bg:pipewire"]);
        compare(M.filterGroups(gs, " "), gs);
        const rows = M.flatten(M.filterGroups(gs, "zen"), {}, "zen");
        compare(rows.map(r => r.type), ["section", "group"]);
        const open = M.flatten([byKey(gs, "app:zen")], { "app:zen": true }, "");
        compare(open.map(r => r.key ?? r.section), ["apps", "app:zen", "pid:10", "pid:11"]);
    }

    function test_selectAfterRefresh() {
        const r = keys => keys.map(k => k === "S" ? { type: "section" } : { type: "group", key: k });
        compare(M.selectAfterRefresh(r(["S", "a", "b", "c"]), r(["S", "c", "b", "a"]), "b"), "b");   // follows the item
        compare(M.selectAfterRefresh(r(["S", "a", "b", "c"]), r(["S", "a", "c"]), "b"), "c");        // gone: same position
        compare(M.selectAfterRefresh(r(["S", "a", "b"]), r(["S", "a"]), "b"), "a");                  // clamped
        compare(M.selectAfterRefresh(r(["S", "a"]), r(["S"]), "a"), "");
    }

    function test_step() {
        const rows = [{ type: "section" }, { type: "group", key: "a" }, { type: "section" }, { type: "group", key: "b" }];
        compare(M.step(rows, "a", 1), "b");
        compare(M.step(rows, "b", 1), "b");
        compare(M.step(rows, "b", -1), "a");
        compare(M.step(rows, "", 1), "a");
    }

    function test_stillRunning() {
        verify(!M.stillRunning(1000, 3999, true));
        verify(M.stillRunning(1000, 4000, true));
        verify(!M.stillRunning(1000, 9000, false));
    }

    // A search must select a row that itself matches: a group shown only
    // for a matching process must not be picked (Delete would close the
    // whole app).
    function test_firstMatch() {
        const gs = M.group(procs(), wins(), {}, 70);
        const zsh = M.flatten(M.filterGroups(gs, "zsh"), {}, "zsh");
        compare(M.firstMatch(zsh, "zsh"), "pid:21");
        const zen = M.flatten(M.filterGroups(gs, "zen"), {}, "zen");
        compare(M.firstMatch(zen, "zen"), "app:zen");
        const pid = M.flatten(M.filterGroups(gs, "51"), {}, "51");
        compare(M.firstMatch(pid, "51"), "pid:51");
        compare(M.firstMatch(zen, " "), "");
        compare(M.firstMatch([], "x"), "");
    }
}
