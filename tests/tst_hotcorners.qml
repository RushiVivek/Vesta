import QtQuick
import QtTest
import "../services/lib/hotcorners.js" as H

TestCase {
    name: "HotCorners"

    function test_cornersDefaults() {
        const c = H.normalizeCorners(undefined);
        compare(c.topLeft.action, "focus");
        compare(c.topLeft.arg, "");
        compare(c.topRight.action, "none");
        compare(c.bottomLeft.action, "none");
        compare(c.bottomRight.action, "none");
    }

    function test_cornersJunk() {
        compare(H.normalizeCorners("x").topLeft.action, "focus");
        compare(H.normalizeCorners({ topLeft: { action: "boom" } }).topLeft.action, "none");
        compare(H.normalizeCorners({ topRight: { action: "app", arg: "" } }).topRight.action, "none");
        compare(H.normalizeCorners({ topRight: { action: "command" } }).topRight.action, "none");
        const c = H.normalizeCorners({ bottomLeft: { action: "special", arg: 5 }, bottomRight: { action: "grid", arg: 7 } });
        compare(c.bottomLeft.action, "special");
        compare(c.bottomLeft.arg, "5");
        compare(c.bottomRight.arg, "7");
    }
}
