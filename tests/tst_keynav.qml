import QtQuick
import QtTest
import "../services/lib/keynav.js" as K

TestCase {
    name: "KeyNav"

    // Arrow keys stop at the ends instead of wrapping.
    function test_stepClamps() {
        compare(K.step(4, 1, 1), 2);
        compare(K.step(4, 1, -1), 0);
        compare(K.step(4, 0, -1), 0);
        compare(K.step(4, 3, 1), 3);
    }
    // Nothing highlighted yet: down starts at the top, up at the bottom.
    function test_stepFromNothing() {
        compare(K.step(4, -1, 1), 0);
        compare(K.step(4, -1, -1), 3);
    }
    // An index past the end (the list shrank) comes back inside it.
    function test_stepAfterShrink() {
        compare(K.step(2, 5, 1), 1);
        compare(K.step(2, 5, -1), 1);
    }
    function test_stepEmpty() {
        compare(K.step(0, 0, 1), -1);
        compare(K.step(0, -1, -1), -1);
    }

    readonly property var opts: [{ id: "a" }, { id: "b" }, { id: "c" }]

    function test_neighbour() {
        compare(K.neighbour(opts, "b", 1), "c");
        compare(K.neighbour(opts, "b", -1), "a");
        compare(K.neighbour(opts, "c", 1), "c");
        compare(K.neighbour(opts, "a", -1), "a");
    }
    // A saved value that isn't one of the options: the first arrow lands on an end.
    function test_neighbourUnknown() {
        compare(K.neighbour(opts, "zz", 1), "a");
        compare(K.neighbour(opts, "zz", -1), "c");
        compare(K.neighbour([], "a", 1), "");
    }

    function test_levelStepsFivePercent() {
        compare(K.level(0.5, 1), 0.55);
        compare(K.level(0.5, -1), 0.45);
        // No float drift after many steps.
        let v = 0;
        for (let i = 0; i < 7; i++)
            v = K.level(v, 1);
        compare(v, 0.35);
    }
    function test_levelClamps() {
        compare(K.level(0.98, 1), 1);
        compare(K.level(0.02, -1), 0);
        compare(K.level(1.2, 1), 1);
    }
}
