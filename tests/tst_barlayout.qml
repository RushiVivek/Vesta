import QtQuick
import QtTest
import "../services/lib/barlayout.js" as B

TestCase {
    name: "BarLayout"

    function test_defaultIsTodaysBar() {
        compare(B.normalize(null, []), { left: ["workspaces"], center: ["clock", "media"], right: ["tray", "bell", "indicators"] });
        compare(B.normalize({}, undefined), B.DEFAULT);
    }
    // Before barLayout existed, barHidden hid items; those start unused.
    function test_oldHiddenStartUnused() {
        compare(B.normalize({}, ["tray", "media"]), { left: ["workspaces"], center: ["clock"], right: ["bell", "indicators"] });
    }
    function test_savedLayoutWins() {
        const saved = { left: ["clock"], center: [], right: ["workspaces", "bell"] };
        compare(B.normalize(saved, ["bell"]), saved);
    }
    // Hand edits: unknown names, repeats and non-lists are ignored.
    function test_junkIgnored() {
        compare(B.normalize({ left: ["clock", "nope", "clock"], center: "x", right: ["clock", 3, "tray"] }, []),
                { left: ["clock"], center: [], right: ["tray"] });
        compare(B.normalize([1, 2], []), B.DEFAULT);
    }
    function test_unused() {
        compare(B.unused({ left: ["clock"], center: [], right: ["tray"] }), ["workspaces", "media", "bell", "indicators"]);
        compare(B.unused(B.DEFAULT), []);
    }
    function test_moveBetweenZones() {
        compare(B.move(B.DEFAULT, "tray", "left", 0), { left: ["tray", "workspaces"], center: ["clock", "media"], right: ["bell", "indicators"] });
    }
    function test_moveWithinZone() {
        // Index is where it lands among the others in that zone.
        compare(B.move(B.DEFAULT, "tray", "right", 2).right, ["bell", "indicators", "tray"]);
        compare(B.move(B.DEFAULT, "indicators", "right", 0).right, ["indicators", "tray", "bell"]);
    }
    function test_moveToUnused() {
        const l = B.move(B.DEFAULT, "media", "unused", 0);
        compare(l.center, ["clock"]);
        compare(B.unused(l), ["media"]);
    }
    function test_moveIndexClamped() {
        compare(B.move(B.DEFAULT, "clock", "left", 99).left, ["workspaces", "clock"]);
        compare(B.move(B.DEFAULT, "clock", "left", -5).left, ["clock", "workspaces"]);
    }
    function test_moveDoesNotChangeInput() {
        const before = JSON.stringify(B.DEFAULT);
        B.move(B.DEFAULT, "tray", "left", 0);
        compare(JSON.stringify(B.DEFAULT), before);
    }
}
