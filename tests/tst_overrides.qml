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
}
