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

    // A turned hang frame reaches lower than its height (its body sticks out
    // sideways from the hand): measured on its turned corners.
    function test_hangDepthTurned() {
        const m = { w: 67, h: 56, hx: 13, hy: 0 };
        compare(Sw.hangDepth(m, 0, 1), 56);
        verify(Sw.hangDepth(m, 0.5, 1) > 56, Sw.hangDepth(m, 0.5, 1));
        verify(Sw.hangDepth(m, -0.5, -1) > 56, "mirrored the same");
        fuzzyCompare(Sw.hangDepth(m, 0.5, 1), Sw.hangDepth(m, -0.5, -1), 0.001);
    }

    // The whole turned frame stays on screen through the swing, at size 2.
    function test_swingPoseFrameAboveGround() {
        const m = { w: 67, h: 56, hx: 13, hy: 0 }, scale = 4, ground = 1054;
        for (const face of [1, -1]) {
            const p0 = Sw.pendulumStart({ x: 960 - face * 200, y: 800 }, { x: face > 0 ? 1920 : 0, y: 108 });
            for (let v = 0; v <= 1; v += 0.02) {
                const p = Sw.swingPose(p0, { x: face > 0 ? 1920 - 900 * v : 900 * v, y: 108 }, v, ground, m, true, face, scale);
                const bottom = p.y + Sw.hangDepth(m, p.angle, face) * scale;
                verify(bottom <= ground + 0.001, "face " + face + " v " + v + " bottom " + bottom);
            }
        }
    }

    // The window being moved, drawn where its workspace is during the slide:
    // the web pulling it hooks the point of it nearest to him.
    function test_tetherPoint() {
        // Going right: the new workspace starts at the seam.
        const win = { x: 100, y: 200, w: 400, h: 300, old: false };
        compare(Sw.tetherPoint(win, 1000, 1, 1920, { x: 900, y: 800 }), { x: 1100, y: 350 });
        compare(Sw.tetherPoint(win, 1000, 1, 1920, { x: 1300, y: 800 }), { x: 1300, y: 350 });
        // Still on the old workspace (Hyprland hasn't moved it yet): it sits
        // left of the seam.
        compare(Sw.tetherPoint({ x: 100, y: 200, w: 400, h: 300, old: true }, 1000, 1, 1920, { x: 900, y: 800 }), { x: -420, y: 350 });
        // Going left: the new workspace ends at the seam.
        compare(Sw.tetherPoint(win, 1000, -1, 1920, { x: 1500, y: 800 }), { x: 1000 - 1920 + 500, y: 350 });
        compare(Sw.tetherPoint(null, 1000, 1, 1920, { x: 0, y: 0 }), null);
    }
}
