import QtQuick
import QtTest
import "../core/lib/overrides.js" as O

TestCase {
    name: "Overrides"

    function mon(v) {
        return Object.assign({ mode: "1920x1080@144.00", position: "0x0", scale: 1, enabled: true }, v || {});
    }

    function test_recordNew() {
        compare(O.record({}, "k", 2, 1), { k: { value: 2, base: 1 } });
    }
    function test_recordKeepsFirstBase() {
        const a = O.record({}, "k", 2, 1);
        compare(O.record(a, "k", 3, 2), { k: { value: 3, base: 1 } });
    }
    function test_recordDropsWhenBackToBase() {
        const a = O.record(O.record({}, "k", 2, 1), "k", 3, 2);
        compare(O.record(a, "k", 1, 3), {});
    }
    function test_decide() {
        const o = { value: 2, base: 1 };
        compare(O.decide(o, 2), "keep");
        compare(O.decide(o, 1), "reapply");
        compare(O.decide(o, 5), "drop");
    }
    function test_decideMalformed() {
        compare(O.decide(null, 1), "drop");
        compare(O.decide({ value: 2 }, 2), "drop");
        compare(O.decide(5, 1), "drop");
    }
    function test_decideMonitorPlugged() {
        const o = { value: mon({ scale: 1.5 }), base: mon() };
        compare(O.decideMonitor(o, mon({ scale: 1.5 }), true), "keep");
        compare(O.decideMonitor(o, mon({ scale: 1.5, position: "10x0" }), true), "reapply");
        compare(O.decideMonitor(o, mon({ scale: 2 }), true), "reapply");
    }
    function test_decideMonitorPositionIgnored() {
        const o = { value: mon({ scale: 1.5 }), base: mon() };
        compare(O.decideMonitor(o, mon({ position: "5x5" }), false), "reapply");
        compare(O.decideMonitor(o, mon({ scale: 1.25 }), false), "drop");
        compare(O.decideMonitor(o, mon({ scale: 1.5 }), false), "keep");
        compare(O.decideMonitor(o, mon({ scale: 1.5, position: "9x9" }), false), "reapply");
        compare(O.decideMonitor(null, mon(), false), "drop");
    }
    function test_decideMonitorMalformed() {
        const bad = [{ value: mon(), base: null }, { value: 3, base: mon() }, null];
        for (const o of bad) {
            compare(O.decideMonitor(o, mon(), true), "drop");
            compare(O.decideMonitor(o, mon(), false), "drop");
        }
    }
    function test_monitorState() {
        const m = { id: 0, name: "eDP-1", width: 1920, height: 1080, refreshRate: 144.00301, x: 0, y: 0, scale: 1, disabled: false };
        compare(O.monitorState(m), { mode: "1920x1080@144.00", position: "0x0", scale: 1, enabled: true });
    }
    function test_monitorLua() {
        compare(O.monitorLua("Chimei 0x1521", mon({ scale: 1.5 })),
            'hl.monitor({ output = "desc:Chimei 0x1521", mode = "1920x1080@144.00", position = "0x0", scale = "1.5" })');
        compare(O.monitorLua("Chimei 0x1521", mon({ enabled: false })),
            'hl.monitor({ output = "desc:Chimei 0x1521", disabled = true })');
    }
    function test_optionValue() {
        compare(O.optionValue({ str: "" }), "");
        compare(O.optionValue({ bool: true }), true);
        compare(O.optionValue({ int: 25 }), 25);
        compare(O.optionValue({ float: 0.5 }), 0.5);
    }
    function test_optionLua() {
        compare(O.optionLua("input:touchpad:natural_scroll", true), "hl.config({ input = { touchpad = { natural_scroll = true } } })");
        compare(O.optionLua("input:kb_layout", 'de"x'), 'hl.config({ input = { kb_layout = "de\\"x" } })');
        compare(O.optionLua("a:b", 2), "hl.config({ a = { b = 2 } })");
    }
    function test_optionValueUnknown() {
        compare(O.optionValue(undefined), undefined);
        compare(O.optionValue({ option: "x" }), undefined);
    }
    function test_decideEdited() {
        const prev = { value: 40, base: 25 };
        // Value changed by hand while ours is applied: apply the new one.
        compare(O.decideEdited({ value: 60, base: 25 }, prev, 40, false), "reapply");
        // A new entry, or the config's value in place: the usual rule.
        compare(O.decideEdited({ value: 60, base: 25 }, undefined, 25, false), "reapply");
        compare(O.decideEdited({ value: 60, base: 25 }, undefined, 40, false), "drop");
        compare(O.decideEdited({ value: 40, base: 25 }, prev, 40, false), "keep");
        // Malformed stays dropped.
        compare(O.decideEdited({ value: 60 }, prev, 40, false), "drop");
        const m = { value: mon({ scale: 1.5 }), base: mon() };
        compare(O.decideEdited({ value: mon({ scale: 2 }), base: mon() }, m, mon({ scale: 1.5 }), true), "reapply");
    }
    function test_validOptionKey() {
        verify(O.validOptionKey("input:touchpad:natural_scroll"));
        verify(O.validOptionKey("input:kb_layout"));
        verify(!O.validOptionKey("input:x; dispatch exec rm"));
        verify(!O.validOptionKey("a = 1 }) os.execute('x') hl.config({ b"));
        verify(!O.validOptionKey(""));
    }
    function test_validOptionValue() {
        verify(O.validOptionValue("de"));
        verify(O.validOptionValue(""));
        verify(O.validOptionValue(40));
        verify(O.validOptionValue(-0.5));
        verify(O.validOptionValue(false));
        verify(!O.validOptionValue(["1", "os.execute('x')"]));
        verify(!O.validOptionValue({ a: 1 }));
        verify(!O.validOptionValue(null));
        verify(!O.validOptionValue(undefined));
        verify(!O.validOptionValue(NaN));
        verify(!O.validOptionValue(Infinity));
    }
    function test_optionLuaRefusesBadValue() {
        compare(O.optionLua("input:repeat_rate", ["1", "os.execute('x')"]), null);
        compare(O.optionLua("input:repeat_rate", { a: 1 }), null);
    }
    function test_readBatch() {
        compare(O.readBatch(["input:a", "input:b"], true), "getoption input:a; getoption input:b; monitors all");
        compare(O.readBatch(["input:a"], false), "getoption input:a");
        compare(O.readBatch([], true), "monitors all");
    }
    function test_batchReplies() {
        const text = '{"option": "input:repeat_rate", "int": 25, "set": false }\n\n\n[{\n    "name": "eDP-1"\n}]\n\n\nno such option\n\n\n{"option": "input:kb_layout", "str": "", "set": true }\n';
        const r = O.batchReplies(text, 4);
        compare(r[0].int, 25);
        compare(r[1][0].name, "eDP-1");
        compare(r[2], undefined);
        compare(r[3].str, "");
        compare(O.batchReplies(text, 3), null);
        compare(O.batchReplies("[]\n", 1), [[]]);
    }
    function test_wouldBlackout() {
        const off = mon({ enabled: false });
        const a = { description: "A", disabled: false };
        const b = { description: "B", disabled: false };
        const bOff = { description: "B", disabled: true };
        // The only monitor: skipped.
        verify(O.wouldBlackout([a], "A", off));
        // Another monitor is on: applied.
        verify(!O.wouldBlackout([a, b], "A", off));
        // The others are all off: skipped.
        verify(O.wouldBlackout([a, bOff], "A", off));
        verify(O.wouldBlackout([], "A", off));
        // Turning on, or a bad value, never blacks out.
        verify(!O.wouldBlackout([a], "A", mon()));
        verify(!O.wouldBlackout([a], "A", null));
    }
    function test_parseHeld() {
        const prev = mon();
        compare(O.parseHeld(JSON.stringify({ description: "A", previous: prev })), { description: "A", previous: prev });
        compare(O.parseHeld(""), null);
        compare(O.parseHeld("{"), null);
        compare(O.parseHeld(JSON.stringify({ description: 3, previous: prev })), null);
        compare(O.parseHeld(JSON.stringify({ description: "A", previous: { scale: 1 } })), null);
    }
    // Two off overrides with two monitors on: the first goes off, the second
    // would leave nothing on, so it's skipped.
    function test_wouldBlackoutAfterEarlierOff() {
        const off = mon({ enabled: false });
        const list = [{ description: "A", disabled: false }, { description: "B", disabled: false }];
        const turnedOff = [];
        for (const d of ["A", "B"]) {
            if (!O.wouldBlackout(list, d, off, turnedOff))
                turnedOff.push(d);
        }
        compare(turnedOff, ["A"]);
        verify(O.wouldBlackout(list, "B", off, ["A"]));
        // A third monitor on keeps both possible.
        const three = list.concat([{ description: "C", disabled: false }]);
        verify(!O.wouldBlackout(three, "B", off, ["A"]));
    }

    // Only enabled: false turns a monitor off; anything else is either a
    // full "on" value or not applied at all (validMonitorValue).
    function test_monitorLuaOffOnlyWhenFalse() {
        verify(O.monitorLua("A", mon({ enabled: true })).indexOf("disabled") === -1);
        verify(O.monitorLua("A", { mode: "1920x1080@144.00", position: "0x0", scale: 1 }).indexOf("disabled") === -1);
    }
    function test_validMonitorValue() {
        verify(O.validMonitorValue(mon()));
        verify(O.validMonitorValue({ enabled: false }));
        verify(!O.validMonitorValue({ mode: "1920x1080@144.00", position: "0x0", scale: 1 }));
        verify(!O.validMonitorValue(mon({ enabled: 0 })));
        verify(!O.validMonitorValue(mon({ enabled: null })));
        verify(!O.validMonitorValue([]));
        verify(!O.validMonitorValue(null));
        verify(!O.validMonitorValue(mon({ mode: 3 })));
        verify(!O.validMonitorValue(mon({ scale: "1" })));
        verify(!O.validMonitorValue(mon({ scale: NaN })));
        verify(!O.validMonitorValue(mon({ position: undefined })));
    }
    function test_decideMonitorRejectsArrays() {
        compare(O.decideMonitor({ value: [], base: mon() }, mon(), true), "drop");
        compare(O.decideMonitor({ value: mon(), base: [] }, mon(), false), "drop");
    }
    function test_parseHeldRejectsIncomplete() {
        compare(O.parseHeld(JSON.stringify({ description: "A", previous: { enabled: true } })), null);
        compare(O.parseHeld(JSON.stringify({ description: "A", previous: { enabled: false } })), { description: "A", previous: { enabled: false } });
    }
    function test_toCheck() {
        const all = { "input:a": 1, "monitor:A": 2, "monitor:B": 3 };
        compare(O.toCheck(all, false), all);
        compare(O.toCheck(all, true), { "monitor:A": 2, "monitor:B": 3 });
        compare(O.toCheck(undefined, true), {});
    }
}
