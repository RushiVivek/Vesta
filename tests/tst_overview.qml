import QtQuick
import QtTest
import "../services/lib/overview.js" as O

TestCase {
    name: "Overview"

    function ws(id, monitor, windows) {
        return { id: id, monitor: monitor, windows: windows };
    }
    function win(address, workspace, monitor) {
        return { address: address, workspace: workspace, monitor: monitor };
    }

    function test_extraId() {
        compare(O.extraId([ws(1, "A", 1), ws(2, "A", 0), ws(5, "A", 1)]), 6);
        compare(O.extraId([]), 1);
        compare(O.extraId([ws(-98, "A", 1)]), 1);
        compare(O.extraId([ws(2, "A", 1), ws(-98, "A", 1)]), 3);
    }

    function test_extraCountsOtherMonitors() {
        compare(O.extraId([ws(1, "A", 1), ws(2, "A", 1), ws(7, "B", 1)]), 8);
        compare(O.focusList([ws(1, "A", 1), ws(2, "A", 1), ws(7, "B", 1)], "A").join(), "1,2,8");
    }

    function test_focusList() {
        const w = [ws(3, "A", 1), ws(1, "A", 0), ws(-98, "A", 1), ws(2, "B", 1)];
        compare(O.focusList(w, "A").join(), "1,3,4");
    }

    function test_autoListAddsCurrentEmpty() {
        const w = [ws(1, "A", 2), ws(3, "A", 1), ws(2, "A", 0)];
        compare(O.autoList(w, "A", 2).join(), "1,2,3,4");
    }

    function test_autoListNoDuplicateExtra() {
        const w = [ws(1, "A", 1)];
        // current is the extra id itself: listed once
        compare(O.autoList(w, "A", 2).join(), "1,2");
        compare(O.autoList([ws(1, "A", 1)], "A", 1).join(), "1,2");
        compare(O.autoList([], "A", 1).join(), "1");
    }

    function test_fixedListSkipsOtherMonitor() {
        const w = [ws(2, "B", 1), ws(1, "A", 1)];
        compare(O.fixedList(w, "A", 3, 2).join(), "1,3,4,5,6");
    }

    function test_gridShape() {
        const cases = [[1, 2, 2], [4, 2, 2], [5, 3, 2], [6, 3, 2], [7, 3, 3], [9, 3, 3], [10, 3, 4]];
        for (const c of cases) {
            const s = O.gridShape(c[0]);
            compare(s.cols, c[1], "cols for " + c[0]);
            compare(s.rows, c[2], "rows for " + c[0]);
        }
    }

    function test_gridStep() {
        // 5 items in 3 columns: row0 = 0,1,2 ; row1 = 3,4
        compare(O.gridStep(0, 5, 3, "left"), 0);
        compare(O.gridStep(0, 5, 3, "up"), 0);
        compare(O.gridStep(0, 5, 3, "right"), 1);
        compare(O.gridStep(0, 5, 3, "down"), 3);
        compare(O.gridStep(2, 5, 3, "right"), 2);
        compare(O.gridStep(2, 5, 3, "down"), 2); // no item below
        compare(O.gridStep(4, 5, 3, "right"), 4); // last item
        compare(O.gridStep(4, 5, 3, "down"), 4);
        compare(O.gridStep(3, 5, 3, "left"), 3);
        compare(O.gridStep(3, 5, 3, "up"), 0);
    }

    function test_stripStep() {
        compare(O.stripStep(0, 4, -1), 0);
        compare(O.stripStep(3, 4, 1), 3);
        compare(O.stripStep(1, 4, 1), 2);
        compare(O.stripStep(0, 0, 1), 0);
    }

    function test_touchAndPrune() {
        compare(O.touch(["a", "b", "c"], "c").join(), "c,a,b");
        compare(O.touch(["a"], "z").join(), "z,a");
        compare(O.prune(["a", "b", "c"], ["c", "a"]).join(), "a,c");
    }

    function test_withHistory() {
        const clients = [{ address: "c", focusHistoryID: 2 }, { address: "a", focusHistoryID: 0 }, { address: "b", focusHistoryID: 1 }, { address: "x", focusHistoryID: -1 }];
        compare(O.withHistory([], clients).join(), "a,b,c");
        compare(O.withHistory(["b"], clients).join(), "b,a,c");
        compare(O.withHistory(["z"], []).join(), "z");
    }

    function test_switcherListMru() {
        const wins = [win("a", 1, "A"), win("b", 2, "A"), win("c", 1, "B"), win("d", -98, "A"), win("e", 3, "A"), win("f", 1, "A")];
        compare(O.switcherList(["b", "a", "c", "d"], wins, "A", 1, "all").join(), "b,a,e,f");
    }

    function test_switcherScope() {
        const wins = [win("a", 1, "A"), win("b", 2, "A"), win("f", 1, "A")];
        compare(O.switcherList(["b", "a"], wins, "A", 1, "workspace").join(), "a,f");
    }

    function test_switcherEmpty() {
        compare(O.switcherList([], [], "A", 1, "all").length, 0);
        compare(O.firstPick([]), 0);
        compare(O.firstPick(["a"]), 0);
        compare(O.firstPick(["a", "b"]), 1);
    }

    function test_prunePick() {
        let r = O.prunePick(["a", "b", "c"], 2, ["a", "c"]);
        compare(r.list.join(), "a,c");
        compare(r.index, 1);
        r = O.prunePick(["a", "b", "c"], 1, ["a", "c"]);
        compare(r.index, 1);
        r = O.prunePick(["a", "b", "c"], 2, ["a"]);
        compare(r.index, 0);
        r = O.prunePick(["a"], 0, []);
        compare(r.list.length, 0);
        compare(r.index, 0);
    }

    function test_cycle() {
        compare(O.cycle(0, 3, 1), 1);
        compare(O.cycle(2, 3, 1), 0);
        compare(O.cycle(0, 3, -1), 2);
        compare(O.cycle(0, 0, 1), 0);
    }

    function test_normalizeDefaults() {
        compare(JSON.stringify(O.normalize({})), JSON.stringify({ gridMode: "auto", gridCols: 3, gridRows: 2, altTabScope: "all" }));
        compare(JSON.stringify(O.normalize(undefined)), JSON.stringify({ gridMode: "auto", gridCols: 3, gridRows: 2, altTabScope: "all" }));
    }

    function test_normalizeJunk() {
        const n = O.normalize({ gridMode: 3, gridCols: -1, gridRows: 99, altTabScope: "x" });
        compare(n.gridMode, "auto");
        compare(n.gridCols, 1);
        compare(n.gridRows, 4);
        compare(n.altTabScope, "all");
        const m = O.normalize({ gridMode: "fixed", gridCols: 4, gridRows: "z", altTabScope: "workspace" });
        compare(m.gridMode, "fixed");
        compare(m.gridCols, 4);
        compare(m.gridRows, 2);
        compare(m.altTabScope, "workspace");
    }
}
