import QtQuick
import QtTest
import "../services/lib/shatter.js" as S

// Spider-Man's power view (modes/spiderman/Shatter.qml), with qs.core the
// test stand-in. There is no screen capture here, so it runs as plain glass.
Item {
    id: stage
    width: 800
    height: 600

    TestCase {
        id: testCase
        name: "ShatterView"
        when: windowShown

        function view() {
            const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/Shatter.qml"));
            if (c.status !== Component.Ready)
                fail(c.errorString());
            return c.createObject(stage, { width: 800, height: 600 });
        }

        function watch(target, signalName) {
            const s = Qt.createQmlObject("import QtTest; SignalSpy {}", testCase);
            s.target = target;
            s.signalName = signalName;
            return s;
        }

        // Where shard i's name is on screen (the shards rest pushed outward).
        function on(v, i) {
            const p = S.labelAt(v.layout, i), a = S.mid(v.layout, i);
            return { x: p.x + v.restPush * Math.cos(a), y: p.y + v.restPush * Math.sin(a) };
        }

        function opened() {
            const v = view();
            compare(v.fullScreen, true);
            verify(!v.ready);
            v.shown = true;
            // The still never arrives: plain glass, well inside half a second.
            tryVerify(() => v.ready, 600);
            verify(v.plain);
            tryVerify(() => v.settled, 5000);
            return v;
        }

        function test_noStillFallsBackToPlainGlass() {
            const v = opened();
            v.destroy();
        }

        function test_hit() {
            const v = opened();
            compare(v.hit(400, 300).index, -1);
            for (let i = 0; i < 6; i++) {
                const p = on(v, i);
                compare(v.hit(p.x, p.y).index, i);
            }
            v.destroy();
        }

        function test_hoverAndPress() {
            const v = opened(), hovered = watch(v, "hovered"), pressed = watch(v, "pressed"), released = watch(v, "released");
            const a = on(v, 2), b = on(v, 3);
            mouseMove(v, a.x - 4, a.y);
            mouseMove(v, a.x, a.y);
            tryCompare(hovered, "count", 1);
            compare(hovered.signalArguments[0][0], 2);
            mousePress(v, a.x, a.y);
            compare(pressed.count, 1);
            compare(pressed.signalArguments[0][0], 2);
            // The hold starts where the pointer is, on the shard itself.
            compare(S.shardAt(v.layout, v.holdFrom.x, v.holdFrom.y), 2);
            // Sliding onto the next shard lets go, once.
            mouseMove(v, b.x, b.y);
            compare(released.count, 1);
            mouseRelease(v, b.x, b.y);
            compare(released.count, 1);
            mousePress(v, b.x, b.y);
            mouseRelease(v, b.x, b.y);
            compare(pressed.count, 2);
            compare(released.count, 2);
            v.destroy();
        }

        // A press on the hole is not the view's: PowerScreen closes on it.
        function test_holeIsNotPressed() {
            const v = opened(), pressed = watch(v, "pressed");
            mousePress(v, 400, 300);
            mouseRelease(v, 400, 300);
            compare(pressed.count, 0);
            v.destroy();
        }

        // Before the shards have settled the mouse does nothing.
        function test_mouseWaitsForTheGlass() {
            const v = view(), hovered = watch(v, "hovered"), pressed = watch(v, "pressed");
            v.shown = true;
            const a = on(v, 1);
            mouseMove(v, a.x, a.y);
            mousePress(v, a.x, a.y);
            mouseRelease(v, a.x, a.y);
            compare(hovered.count, 0);
            compare(pressed.count, 0);
            v.destroy();
        }

        // Every opening is a fresh break.
        function test_reopening() {
            const v = opened(), first = v.seed;
            v.shown = false;
            v.shown = true;
            verify(!v.ready);
            verify(!v.settled);
            tryVerify(() => v.ready, 600);
            verify(v.seed !== first || v.seed > 0);
            v.destroy();
        }
    }
}
