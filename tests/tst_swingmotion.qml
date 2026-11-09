import QtQuick
import QtTest
import "../modes/spiderman/lib/swing.js" as Sw

// Spider-Man's swing maths (modes/spiderman/lib/swing.js).
TestCase {
    name: "SwingMotion"

    function test_runX() {
        compare(Sw.runX(1, 1000, 0), 180);
        compare(Sw.runX(1, 1000, 1), 460);
        compare(Sw.runX(-1, 1000, 0), 820);
        compare(Sw.runX(-1, 1000, 1), 540);
    }

    // However big he is or wherever the line hooks, his feet stay above the
    // bottom of the screen.
    function test_swingStaysAboveGround() {
        const ground = 1028, hangBelow = 300, lowest = ground - hangBelow;
        for (const start of [{ x: 900, y: 900 }, { x: 200, y: 1000 }, { x: 1700, y: 950 }]) {
            const p0 = Sw.pendulumStart(start, { x: 1920, y: 108 });
            for (let v = 0; v <= 1; v += 0.02) {
                const p = Sw.pendulum(p0, { x: 1920 - 900 * v, y: 108 }, v, lowest);
                verify(p.y <= lowest + 0.001, JSON.stringify(start) + " v=" + v + " y=" + p.y);
            }
        }
    }

    // The pendulum starts exactly where he is: a chain in the other direction
    // carries on from his hand.
    function test_chainOpposite() {
        const hand = { x: 700, y: 600 }, anchor = { x: 0, y: 108 };
        const p0 = Sw.pendulumStart(hand, anchor);
        const p = Sw.pendulum(p0, anchor, 0, 5000);
        fuzzyCompare(p.x, 700, 0.01);
        fuzzyCompare(p.y, 600, 0.01);
        // Going left, the anchor is left of him: he swings toward it and past.
        const later = Sw.pendulum(p0, anchor, 1, 5000);
        verify(later.x < anchor.x + 1, "passes under the anchor: " + later.x);
    }

    // Let go at the hand, land with it at the right place exactly when the
    // switch ends.
    function test_landsAtSlideEnd() {
        const rel = { x: 900, y: 500 };
        const p = Sw.flight(rel, 1000, 900, 0.25, 0.25, 4800);
        fuzzyCompare(p.x, 1000, 0.01);
        fuzzyCompare(p.y, 900, 0.01);
        const mid = Sw.flight(rel, 1000, 900, 0.25, 0.1, 4800);
        verify(mid.x > 900 && mid.x < 1000);
    }
}
