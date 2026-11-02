import QtQuick
import QtTest
import "../services/lib/launcher.js" as L

TestCase {
    name: "Launcher"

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
        compare(L.rank(rows, "ze", { "app:a": 5, "app:b": 9 }).map(r => r.id), ["app:b", "app:a"]);
        compare(L.rank(rows, "ze", {}).map(r => r.id), ["app:a", "app:b"]);   // then A-Z
        compare(L.rank(rows, "zen", { "app:a": 99 }).map(r => r.id), ["app:b"]);   // better match wins over recency
        compare(L.rank(rows, "  ", {}), []);
    }

    function test_rankActionsAfterAppsOnTies() {
        const rows = [{ id: "app:a", kind: "Action", name: "Zed: New window" }, { id: "app:b", kind: "App", name: "Zen Private" }];
        compare(L.rank(rows, "ze", {}).map(r => r.name), ["Zen Private", "Zed: New window"]);
        compare(L.rank(rows, "ze", { "app:a": 9 }).map(r => r.name), ["Zed: New window", "Zen Private"]);   // recency still first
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
    function test_recencyBonus() {
        const b = L.recencyBonus({ "app:a": 30, "app:b": 20, "app:c": 10 });
        compare(b["app:a"], 250);
        compare(Math.round(b["app:b"]), 167);
        compare(Math.round(b["app:c"]), 83);
        compare(b["app:none"], undefined);
        compare(L.recencyBonus({}), {});
    }

    function test_rankRecencyOutweighsMatch() {
        const rows = [{ id: "app:p", name: "Print Settings" }, { id: "app:z", name: "Zen Private" }];
        // Unused: the name that starts with "pri" wins.
        compare(L.rank(rows, "pri", {}).map(r => r.id), ["app:p", "app:z"]);
        // The most recent app beats it with a weaker (word-start) match.
        compare(L.rank(rows, "pri", { "app:z": 1 }).map(r => r.id), ["app:z", "app:p"]);
    }

    function test_rankSkipsUnknown() {
        compare(L.rank([{ id: "app:a", name: "Zen" }], "z", { "app:gone": 99 }).length, 1);
    }

    function test_gridOrder() {
        const apps = [{ id: "app:c", name: "calc" }, { id: "app:a", name: "Btop" }, { id: "app:z", name: "zen" }, { id: "app:y", name: "Alpha" }];
        compare(L.gridOrder(apps, { "app:z": 2, "app:c": 7 }).map(r => r.id), ["app:c", "app:z", "app:y", "app:a"]);
    }

    function test_gridOrderIgnoresUnknown() {
        compare(L.gridOrder([{ id: "app:a", name: "A" }], { "app:gone": 1 }).length, 1);
    }

    function test_normalizeHistory() {
        compare(L.normalizeHistory("junk"), {});
        compare(L.normalizeHistory(null), {});
        compare(L.normalizeHistory([1, 2]), {});
        compare(L.normalizeHistory({ "app:a": 5, "app:b": "x", "app:c": -1, "app:d": 0 }), { "app:a": 5 });
    }

    function test_recordUse() {
        const h = { "app:a": 1 };
        compare(L.recordUse(h, "app:b", 7), { "app:a": 1, "app:b": 7 });
        compare(h, { "app:a": 1 });   // not mutated
        compare(L.recordUse(h, "web", 7), h);   // fixed rows never recorded
        compare(L.recordUse(h, "terminal", 7), h);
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
        const prev = { "app:a": 5 };
        compare(L.parseHistory('{"app:b": 7, "app:c": "x"}', prev), { "app:b": 7 });
        compare(L.parseHistory('{"app:b": 7,', prev), prev);
        compare(L.parseHistory("", prev), {});           // file removed or emptied on purpose
        compare(L.parseHistory("[1]", prev), {});
    }

    // Each argument reaches the test hook as its own word, never re-read by a shell.
    function test_hookArgv() {
        compare(L.hookArgv("echo >> /tmp/l", ["kitty", "-e", "sh", "-c", "x; touch /tmp/pwned"]),
            ["sh", "-c", "echo >> /tmp/l \"$@\"", "vesta-launch", "kitty", "-e", "sh", "-c", "x; touch /tmp/pwned"]);
    }
}
