import QtQuick
import QtTest
import "../core/lib/lead.js" as L

TestCase {
    name: "Lead"

    function test_dispatchLua() {
        compare(L.dispatchLua("focus", "3"), 'hl.dsp.focus({ workspace = "3" })');
        compare(L.dispatchLua("move", "e+1"), 'hl.dsp.window.move({ workspace = "e+1" })');
        compare(L.dispatchLua("rm", "3"), "");
    }

    function test_dispatchLuaEscapes() {
        compare(L.dispatchLua("focus", 'it\'s "x"\\'), 'hl.dsp.focus({ workspace = "it\'s \\"x\\"\\\\" })');
    }

    // A control character (a newline in the install path, say) would end
    // or break the literal; Lua's \ddd escape keeps it a string.
    function test_luaStringControlChars() {
        compare(L.luaString("a\nb\u0001c\u007f9"), '"a\\010b\\001c\\1279"');
    }

    function test_targetNumbers() {
        compare(L.targetId("4", 2, [1, 2, 4], []), 4);
        compare(L.targetId("+1", 2, [1, 2, 4], []), 3);
        compare(L.targetId("r-5", 2, [1, 2, 4], []), 1);
    }

    function test_targetExisting() {
        compare(L.targetId("e+1", 2, [1, 2, 4], []), 4);
        compare(L.targetId("e+1", 4, [1, 2, 4], []), 1);
        compare(L.targetId("e-1", 1, [1, 2, 4], []), 4);
        compare(L.targetId("m+2", 1, [1, 2, 4], []), 4);
    }

    function test_targetOnOtherMonitor() {
        compare(L.targetId("7", 2, [1, 2], [7]), null);
    }

    function test_targetUnknown() {
        for (const t of ["previous", "special:magic", "name:web", ""])
            compare(L.targetId(t, 2, [1, 2, 4], []), null, t);
    }

    function test_direction() {
        compare(L.direction(2, 4), 1);
        compare(L.direction(4, 1), -1);
        compare(L.direction(3, 3), 0);
        compare(L.direction(3, null), 0);
    }

    function test_followDir() {
        compare(L.followDir({ "DP-1": 2 }, "DP-1", 5), 1);
        compare(L.followDir({ "DP-1": 5 }, "DP-1", 2), -1);
        compare(L.followDir({ "DP-1": 2 }, "DP-1", 2), 0);
        compare(L.followDir({ "DP-1": 2 }, "HDMI-A-1", 5), 0);
        compare(L.followDir({ "DP-1": 2 }, "DP-1", -98), 0);
    }

    function test_leadLua() {
        const o = { curve: [0.5, 0, 0.3, 1.12], ms: 500, speed: 1, script: "/s/core/lead.lua", call: "qs -p '/s' ipc call workspace go" };
        const text = L.leadLua(o);
        verify(text.indexOf("points = { {0.5, 0}, {0.3, 1.12} }") !== -1, text);
        verify(text.indexOf("speed = 5,") !== -1, text);
        verify(text.indexOf('dofile("/s/core/lead.lua")') !== -1, text);
        verify(text.indexOf("VESTA_LEAD = { call = \"qs -p '/s' ipc call workspace go\" }") !== -1, text);
        verify(!text.startsWith("--"));
        verify(L.leadLua(Object.assign({}, o, { speed: 2 })).indexOf("speed = 2.5,") !== -1);
        verify(L.leadLua(Object.assign({}, o, { speed: 9 })).indexOf("speed = 2.5,") !== -1);
    }

    // A second press during a windup: the pending switch goes now, then this one.
    function test_goPlan() {
        compare(L.goPlan({ animated: false, pending: false, dir: 1 }), "now");
        compare(L.goPlan({ animated: true, pending: false, dir: 0 }), "now");
        compare(L.goPlan({ animated: true, pending: true, dir: 1 }), "flush");
        compare(L.goPlan({ animated: true, pending: false, dir: -1 }), "lead");
    }

    // Held or mashed keys: a press soon after a switch went out goes at
    // once (shown as a follow), not into a second windup.
    function test_quickRepeatGoesNow() {
        compare(L.goPlan({ animated: true, pending: false, dir: 1, recent: true }), "now");
        compare(L.goPlan({ animated: true, pending: false, dir: 1, recent: false }), "lead");
        compare(L.goPlan({ animated: true, pending: true, dir: 1, recent: true }), "flush");
    }

    function test_repeatDuringWindupFlushes() {
        compare(L.goPlan({ animated: true, pending: true, dir: -1 }), "flush");
        // Even a press that wouldn't slide must not overtake the pending one.
        compare(L.goPlan({ animated: true, pending: true, dir: 0 }), "flush");
    }
}
