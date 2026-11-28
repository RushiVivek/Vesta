import QtQuick
import QtTest
import "../services/lib/launcher.js" as L

TestCase {
    name: "Launcher"

    // A record entry: opened `count` times, last at `last`.
    function h(count, last) {
        return { count: count, last: last };
    }

    function test_matchScore() {
        verify(L.matchScore("ze", "Zen Browser", []) > L.matchScore("ze", "Dolphin Zen", []));   // prefix > word start
        verify(L.matchScore("br", "Zen Browser", []) > L.matchScore("ows", "Zen Browser", []));  // word start > contains
        verify(L.matchScore("ows", "Zen Browser", []) > L.matchScore("web", "Zen Browser", ["Web Browser"]));   // name contains > extra
        verify(L.matchScore("web", "Zen Browser", ["Web Browser"]) > L.matchScore("zbr", "Zen Browser", []));     // extra > in-order letters
        verify(L.matchScore("zbr", "Zen Browser", []) > 0);   // in-order letters still match
        compare(L.matchScore("xyz", "Zen Browser", []), 0);
        compare(L.matchScore("ZE", "zen", []), L.matchScore("ze", "zen", []));   // any case
        compare(L.matchScore("", "zen", []), 0);
    }

    function test_rankUsesHistoryForTies() {
        const rows = [{ id: "app:a", name: "Zed" }, { id: "app:b", name: "Zen" }];
        compare(L.rank(rows, "ze", { "app:a": h(1, 5), "app:b": h(1, 9) }).map(r => r.id), ["app:b", "app:a"]);
        compare(L.rank(rows, "ze", {}).map(r => r.id), ["app:a", "app:b"]);   // then A-Z
        compare(L.rank(rows, "zen", { "app:a": h(9, 99) }).map(r => r.id), ["app:b"]);   // no match stays out
        compare(L.rank(rows, "  ", {}), []);
    }

    function test_rankActionsAfterAppsOnTies() {
        const rows = [{ id: "app:a", kind: "Action", name: "Zed: New window" }, { id: "app:b", kind: "App", name: "Zen Private" }];
        compare(L.rank(rows, "ze", {}).map(r => r.name), ["Zen Private", "Zed: New window"]);
        compare(L.rank(rows, "ze", { "app:a": h(1, 9) }).map(r => r.name), ["Zed: New window", "Zen Private"]);   // use still first
    }

    function test_rankKindOrderOnTies() {
        const rows = [{ id: "page:n", kind: "Settings", name: "Open Night light settings" },
            { id: "toggle:n", kind: "Toggle", name: "Toggle Night light" },
            { id: "cmd:n", kind: "Vesta", name: "Night mode" }];
        compare(L.rank(rows, "night", {}).map(r => r.kind), ["Vesta", "Toggle", "Settings"]);   // prefix match first
        compare(L.rank(rows.slice(0, 2), "night", {}).map(r => r.kind), ["Toggle", "Settings"]);
    }

    // Used rows get a bonus in proportion to their place in the record:
    // the most recent 250, the least recent 250 / n, unused nothing.
    // Used rows get a bonus in proportion to their place in the usage order
    // (most opened first, then most recent): the first 250, the last 250 / n.
    function test_usageBonus() {
        const b = L.usageBonus({ "app:a": h(1, 30), "app:b": h(5, 20), "app:c": h(5, 10) });
        compare(b["app:b"], 250);
        compare(Math.round(b["app:c"]), 167);
        compare(Math.round(b["app:a"]), 83);
        compare(b["app:none"], undefined);
        compare(L.usageBonus({}), {});
    }

    function test_rankUsageOutweighsMatch() {
        const rows = [{ id: "app:p", name: "Print Settings" }, { id: "app:z", name: "Zen Private" }];
        // Unused: the name that starts with "pri" wins.
        compare(L.rank(rows, "pri", {}).map(r => r.id), ["app:p", "app:z"]);
        // The most used app beats it with a weaker (word-start) match.
        compare(L.rank(rows, "pri", { "app:z": h(1, 1) }).map(r => r.id), ["app:z", "app:p"]);
    }

    // Opened more often beats opened more recently.
    function test_usageOrder() {
        compare(L.usageOrder({ "app:new": h(1, 99), "app:old": h(30, 5), "app:mid": h(30, 7) }), ["app:mid", "app:old", "app:new"]);
    }

    function test_rankSkipsUnknown() {
        compare(L.rank([{ id: "app:a", name: "Zen" }], "z", { "app:gone": h(1, 99) }).length, 1);
    }

    function test_gridOrder() {
        const apps = [{ id: "app:c", name: "calc" }, { id: "app:a", name: "Btop" }, { id: "app:z", name: "zen" }, { id: "app:y", name: "Alpha" }];
        compare(L.gridOrder(apps, { "app:z": h(1, 2), "app:c": h(1, 7) }).map(r => r.id), ["app:c", "app:z", "app:y", "app:a"]);
        // A list app opened often stays above one just opened once.
        compare(L.gridOrder(apps, { "app:z": h(20, 2), "app:c": h(1, 7) }).map(r => r.id), ["app:z", "app:c", "app:y", "app:a"]);
    }

    function test_gridOrderIgnoresUnknown() {
        compare(L.gridOrder([{ id: "app:a", name: "A" }], { "app:gone": h(1, 1) }).length, 1);
    }

    function test_normalizeHistory() {
        compare(L.normalizeHistory("junk"), {});
        compare(L.normalizeHistory(null), {});
        compare(L.normalizeHistory([1, 2]), {});
        compare(L.normalizeHistory({ "app:a": h(3, 5), "app:b": h("x", 5), "app:c": h(2, -1), "app:d": h(0, 4), "app:e": "x" }), { "app:a": h(3, 5) });
        // The first format (just a timestamp) counts as opened once.
        compare(L.normalizeHistory({ "app:a": 5, "app:b": -1 }), { "app:a": h(1, 5) });
        compare(L.normalizeHistory({ "app:a": h(2.7, 5) }), { "app:a": h(2, 5) });
    }

    function test_recordUse() {
        const r = { "app:a": h(3, 1) };
        compare(L.recordUse(r, "app:a", 7), { "app:a": h(4, 7) });
        compare(L.recordUse(r, "app:b", 7), { "app:a": h(3, 1), "app:b": h(1, 7) });
        compare(r, { "app:a": h(3, 1) });   // not mutated
        compare(L.recordUse(r, "web", 7), r);   // fixed rows never recorded
        compare(L.recordUse(r, "terminal", 7), r);
    }

    function test_searchUrl() {
        compare(L.searchUrl("a b&c'é"), "https://www.google.com/search?q=a%20b%26c'%C3%A9");
    }

    function test_fixedRows() {
        compare(L.fixedRows(" "), []);
        const r = L.fixedRows("ls -la");
        compare(r.map(x => x.id), ["web", "terminal"]);
        compare(r[0].name, "Search Google for 'ls -la'");
        compare(r[1].name, "Run 'ls -la' in terminal");
        compare(r[0].kind, "Web");
        compare(r[1].kind, "Terminal");
    }

    function test_terminalArgv() {
        compare(L.terminalArgv("xdg-terminal-exec", ["yazi"]), ["xdg-terminal-exec", "yazi"]);
        compare(L.terminalArgv("kitty", ["yazi", "-x"]), ["kitty", "-e", "yazi", "-x"]);
    }

    function test_shellInTerminal() {
        compare(L.shellInTerminal("echo 'a'; ls"), ["sh", "-c", "echo 'a'; ls\nexec \"${SHELL:-sh}\""]);
        // A trailing & or a # comment can't swallow the shell that keeps it open.
        compare(L.shellInTerminal("firefox &")[2], "firefox &\nexec \"${SHELL:-sh}\"");
    }

    function test_panelToggle() {
        compare(L.nextView("", "grid"), "grid");
        compare(L.nextView("grid", "grid"), "");
        compare(L.nextView("spotlight", "grid"), "grid");
    }

    // Another Vesta panel still on screen takes the keyboard with it when it
    // goes, so the launcher waits for it.
    function test_mustWait() {
        verify(L.mustWait(true, 0, 10000, 320));
        verify(L.mustWait(false, 9800, 10000, 320));   // closed 0.2 s ago: still fading
        verify(!L.mustWait(false, 9000, 10000, 320));
        verify(!L.mustWait(false, 0, 10000, 320));
        verify(L.mustWait(false, 9500, 10000, 600));    // slower fade: still waiting
    }

    // The overview fades out over 280 ms / motion speed, the other panels 300 ms.
    function test_settleMs() {
        compare(L.settleMs(1), 320);
        compare(L.settleMs(2), 320);
        compare(L.settleMs(0.5), 580);
        compare(L.settleMs(0.1), 580);      // speed is kept to 0.5-2
        compare(L.settleMs(undefined), 320);
    }

    // A hand edit that breaks the JSON keeps what was loaded; it never wipes it.
    function test_parseHistory() {
        const prev = { "app:a": h(1, 5) };
        compare(L.parseHistory('{"app:b": {"count": 2, "last": 7}, "app:c": "x"}', prev), { "app:b": h(2, 7) });
        compare(L.parseHistory('{"app:b": 7,', prev), prev);
        compare(L.parseHistory("", prev), {});           // file removed or emptied on purpose
        compare(L.parseHistory("[1]", prev), {});
    }

    // Each argument reaches the test hook as its own word, never re-read by a shell.
    function test_hookArgv() {
        compare(L.hookArgv("echo >> /tmp/l", ["kitty", "-e", "sh", "-c", "x; touch /tmp/pwned"]),
            ["sh", "-c", "echo >> /tmp/l \"$@\"", "vesta-launch", "kitty", "-e", "sh", "-c", "x; touch /tmp/pwned"]);
    }

    // The browser a web search opens in, as its windows' class: the
    // program's name without a "-bin" ("zen-private.desktop" runs zen-bin,
    // whose windows are "zen").
    function test_programName() {
        compare(L.programName(["/opt/zen-browser-bin/zen-bin", "--private-window", "%u"]), "zen");
        compare(L.programName(["firefox", "%u"]), "firefox");
        compare(L.programName(["env", "FOO=1", "/usr/bin/brave", "%U"]), "brave");
        compare(L.programName([]), "");
        compare(L.programName(null), "");
    }

    // Tab between the forms is a swap, not an entrance or exit.
    function test_formReason() {
        compare(L.formReason("spotlight", "grid"), "swap");
        compare(L.formReason("grid", "spotlight"), "swap");
        compare(L.formReason("", "grid"), "");
        compare(L.formReason("grid", ""), "");
    }
}
