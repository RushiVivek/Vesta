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

    function test_unplacedWorkspaceIgnored() {
        // ws 4 was just made (a window moved to the extra one) and has no
        // monitor yet: the list stays as it was, 4 still the extra
        const w = [ws(1, "A", 1), ws(3, "A", 1), ws(4, "", 0)];
        compare(O.focusList(w, "A").join(), "1,3,4");
        compare(O.autoList(w, "A", 1).join(), "1,3,4");
        compare(O.fixedList(w, "A", 2, 2).join(), "1,2,3,4");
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

    function at(address, x, y) {
        return { address: address, x: x, y: y };
    }

    function test_byPosition() {
        // master on the left, two stacked on the right
        compare(O.byPosition([at("r2", 960, 540), at("m", 0, 0), at("r1", 960, 0)]).join(), "m,r1,r2");
        compare(O.byPosition([at("b", 0, 0), at("a", 0, 0)]).join(), "a,b");
        compare(O.byPosition([]).length, 0);
    }

    function test_byPositionStackedByUse() {
        // monocle: all on one rect, most recently used first
        const w = [at("a", 7, 43), at("b", 7, 43), at("c", 7, 43)];
        compare(O.byPosition(w, ["c", "a"]).join(), "c,a,b");
        // the shown one moved away: the next most recent leads
        compare(O.byPosition([w[0], w[1]], ["c", "b", "a"]).join(), "b,a");
        // the one the layout shows leads, used or not
        const s = [at("a", 7, 43), at("b", 7, 43)];
        s[0].shown = false;
        s[1].shown = true;
        compare(O.byPosition(s, ["a"]).join(), "b,a");
        verify(O.stackRank(s[1], ["a"]) < O.stackRank(s[0], ["a"]));
    }

    function test_cardSpan() {
        let s = O.cardSpan([{ x: 10, w: 900 }, { x: 960, w: 900 }], 1920);
        compare(s.x0, 0);
        compare(s.span, 1920);
        // scrolling: a column left of the screen and two right of it
        s = O.cardSpan([{ x: -950, w: 940 }, { x: 10, w: 940 }, { x: 1930, w: 940 }], 1920);
        compare(s.x0, -950);
        compare(s.span, 2870 + 950);
        compare(O.cardSpan([], 1920).span, 1920);
    }

    function moves(plan) {
        return plan.moves.map(m => m.from + ">" + m.to).join();
    }

    function test_insertIntoGap() {
        const p = O.insertPlan([ws(11, "A", 1), ws(13, "A", 1)], "A", 12, 11);
        verify(p.ok);
        compare(moves(p), "");
        compare(p.target, 12);
        compare(p.focus, 0);
    }

    function test_insertShiftsRun() {
        // 11 12 13 in a row, insert at 12: 13>14 then 12>13
        const p = O.insertPlan([ws(11, "A", 1), ws(12, "A", 2), ws(13, "A", 1), ws(15, "A", 1)], "A", 12, 13);
        verify(p.ok);
        compare(moves(p), "13>14,12>13");
        compare(p.target, 12);
        // the workspace showing was 13: it is 14 now
        compare(p.focus, 14);
    }

    function test_insertRefusedByOtherMonitor() {
        const p = O.insertPlan([ws(1, "A", 1), ws(2, "B", 1), ws(3, "A", 1)], "A", 1, 1);
        verify(!p.ok);
        // a run reaching a workspace with no monitor yet is refused too
        verify(!O.insertPlan([ws(1, "A", 1), ws(2, "", 0)], "A", 1, 1).ok);
        // a gap before the other monitor's one is fine
        verify(O.insertPlan([ws(1, "A", 1), ws(3, "B", 1)], "A", 2, 1).ok);
    }

    function test_insertBeforeFirst() {
        const p = O.insertPlan([ws(1, "A", 1), ws(2, "A", 1), ws(4, "A", 1)], "A", 1, 4);
        verify(p.ok);
        compare(moves(p), "2>3,1>2");
        compare(p.focus, 0);
        verify(!O.insertPlan([ws(1, "A", 1)], "A", 0, 1).ok);
        // special workspaces don't count as in use
        compare(moves(O.insertPlan([ws(-98, "A", 1)], "A", 1, 1)), "");
    }

    function test_stepPick() {
        const l = ["a", "b", "c"];
        compare(O.stepPick(l, "a", 1, false), "b");
        compare(O.stepPick(l, "c", 1, false), "c");
        compare(O.stepPick(l, "a", -1, false), "a");
        compare(O.stepPick(l, "c", 1, true), "a");
        compare(O.stepPick(l, "a", -1, true), "c");
        compare(O.stepPick(l, "z", 1, true), "a");
        compare(O.stepPick([], "a", 1, true), "");
    }

    function test_keepPick() {
        compare(O.keepPick(["a", "b", "c"], "b", ["a", "b", "c", "d"]), "b");
        compare(O.keepPick(["a", "b", "c"], "b", ["a", "c"]), "c");
        compare(O.keepPick(["a", "b", "c"], "c", ["a", "b"]), "b");
        compare(O.keepPick(["a", "b", "c", "d"], "b", ["d"]), "d");
        compare(O.keepPick(["a"], "a", []), "");
        compare(O.keepPick([], "", ["x", "y"]), "x");
        compare(O.keepPick(["a"], "a", ["x"]), "x");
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
        compare(O.switcherList(["b", "a", "c", "d"], wins, "A", 1, "all", 0).join(), "b,a,e,f,d");
    }

    function test_switcherScope() {
        const wins = [win("a", 1, "A"), win("b", 2, "A"), win("f", 1, "A")];
        compare(O.switcherList(["b", "a"], wins, "A", 1, "workspace").join(), "a,f");
    }

    // Special workspaces: listed from every monitor, after the regular
    // windows, unless shown on this monitor right now.
    function test_switcherSpecialsLast() {
        const wins = [win("a", 1, "M"), win("s", -98, "M"), win("b", 2, "M")];
        compare(O.switcherList(["a", "s", "b"], wins, "M", 1, "all", 0).join(), "a,b,s");
    }

    function test_switcherShownSpecialInOrder() {
        const wins = [win("a", 1, "M"), win("s", -98, "M"), win("b", 2, "M")];
        compare(O.switcherList(["a", "s", "b"], wins, "M", 1, "all", -98).join(), "a,s,b");
    }

    function test_switcherSpecialsFromOtherMonitor() {
        const wins = [win("a", 1, "M"), win("s", -97, "N"), win("x", 5, "N")];
        compare(O.switcherList([], wins, "M", 1, "all", 0).join(), "a,s");
    }

    function test_switcherWorkspaceScopeNoSpecials() {
        const wins = [win("a", 1, "M"), win("s", -98, "M")];
        compare(O.switcherList([], wins, "M", 1, "workspace", -98).join(), "a");
    }

    function test_switcherOnlySpecials() {
        const wins = [win("a", 1, "M"), win("s", -98, "M")];
        const list = O.switcherList(["a", "s"], wins, "M", 1, "all", 0);
        compare(list[O.firstPick(list)], "s");
    }

    // A special workspace known only by its name still counts as one.
    function test_switcherSpecialByName() {
        const s = { address: "s", workspace: 0, workspaceName: "special:scratchpad", monitor: "N" };
        compare(O.switcherList(["s", "a"], [win("a", 1, "M"), s], "M", 1, "all", 0).join(), "a,s");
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

    // Alt+arrow: before the selected one (up/left) or after (down/right).
    function test_insertTarget() {
        compare(O.insertTarget("up", 3), 3);
        compare(O.insertTarget("left", 3), 3);
        compare(O.insertTarget("down", 3), 4);
        compare(O.insertTarget("right", 3), 4);
        compare(O.insertTarget("", 3), 0);
    }

    // The focus view steps along its layout's axis; the cross arrows don't
    // step at all (-1), so they leave the selection and the pick alone.
    function test_axisStep() {
        compare(O.axisStep(1, 4, "down", "up", "down"), 2);
        compare(O.axisStep(0, 4, "up", "up", "down"), 0);
        compare(O.axisStep(3, 4, "down", "up", "down"), 3);
        compare(O.axisStep(1, 4, "right", "left", "right"), 2);
        compare(O.axisStep(1, 4, "up", "left", "right"), -1);
        compare(O.axisStep(1, 4, "left", "up", "down"), -1);
    }
}
