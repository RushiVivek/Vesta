import QtQuick
import QtTest
import "../services/lib/shatter.js" as S

// Spider-Man's power view (modes/spiderman/Shatter.qml), with qs.core the
// test stand-in. There is no screen capture here, so it runs as plain glass.
Item {
    id: stage
    width: 800
    height: 600

    // PowerScreen's own area: a press the view doesn't take closes the menu.
    MouseArea {
        id: behind
        property int presses: 0
        anchors.fill: parent
        onPressed: presses++
    }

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
            verify(v.seed !== first);
            v.destroy();
        }

        function pieceAt(v, i) {
            for (const c of v.children)
                for (const p of c.children)
                    if (p.hasOwnProperty("crackAt") && p.index === i)
                        return p;
            return null;
        }

        // A letter held from the first instant: the cracks are there as
        // soon as the glass breaks, as far along as the hold is.
        function test_holdCracksBeforeSettled() {
            const v = view();
            v.shown = true;
            // As PowerScreen does: select, then hold, then the timer runs.
            v.selected = 2;
            v.holdBy = 85;
            v.holding = true;
            v.progress = 0.6;
            tryVerify(() => v.since > 0, 3000);
            verify(!v.settled);
            const p = pieceAt(v, 2);
            verify(p.cracks.length > 0);
            compare(pieceAt(v, 3).cracks.length, 0);
            v.progress = 0;
            v.holding = false;
            // Letting go pulls them back rather than wiping them.
            verify(p.cracks.length > 0);
            tryCompare(p, "cracks", [], 1000);
            v.destroy();
        }

        // An action ran: its shard falls, with its cracks; nothing mends.
        function test_ranShardFalls() {
            const v = opened();
            v.selected = 4;
            v.holding = true;
            v.progress = 1;
            v.holding = false;
            v.progress = 0;
            v.ran = 4;
            v.shown = false;
            verify(v.closing);
            tryVerify(() => v.fall === 1, 2000);
            compare(v.mend, 0);
            verify(pieceAt(v, 4).falls);
            verify(pieceAt(v, 4).cracks.length > 0);
            verify(!pieceAt(v, 3).falls);
            v.destroy();
        }

        // Closed without choosing: the glass pulls back together.
        function test_closeMends() {
            const v = opened();
            v.shown = false;
            tryVerify(() => v.mend === 1, 2000);
            compare(v.fall, 0);
            v.destroy();
        }

        // Closed before the break: the whole screen at once.
        function test_closeDuringShadow() {
            const v = view();
            v.shown = true;
            tryVerify(() => v.ready, 600);
            verify(v.since <= 0);
            v.shown = false;
            compare(v.mend, 1);
            v.destroy();
        }

        // Toggled twice while the close plays: a clean new opening.
        function test_reopenDuringClose() {
            const v = opened();
            v.ran = 1;
            v.shown = false;
            v.ran = -1;
            v.shown = true;
            verify(!v.closing);
            compare(v.fall, 0);
            compare(v.mend, 0);
            compare(v.t, -1);
            tryVerify(() => v.settled, 5000);
            v.destroy();
        }

        // PowerScreen sets the holder and the hold together; whichever
        // arrives first, a mouse hold cracks from the pointer.
        function test_mouseHoldCracksFromThePointer() {
            const v = opened(), a = on(v, 1);
            mousePress(v, a.x, a.y);
            v.selected = 1;
            v.holding = true;
            v.holdBy = "mouse";
            v.progress = 1;
            verify(v.crackFrom !== null);
            const p = pieceAt(v, 1);
            verify(p.cracks.length > 0);
            // The cracks running out (the rings join them further out).
            for (const line of p.holdPaths.filter(l => l.r === undefined)) {
                fuzzyCompare(line[0].x, v.holdFrom.x, 0.01);
                fuzzyCompare(line[0].y, v.holdFrom.y, 0.01);
            }
            mouseRelease(v, a.x, a.y);
            v.destroy();
        }

        // The cracks for one hold are worked out once, not every frame.
        function test_holdPathsOncePerHold() {
            const v = opened();
            v.selected = 1;
            v.holdBy = 76;
            v.holding = true;
            v.progress = 0.2;
            const p = pieceAt(v, 1), first = p.holdPaths;
            verify(first.length > 0);
            v.progress = 0.5;
            v.progress = 0.9;
            verify(p.holdPaths === first);
            v.destroy();
        }

        // A click while he is still coming through is swallowed, not a
        // close; a click on the hole once settled closes.
        function test_earlyClickKeepsTheMenu() {
            behind.presses = 0;
            const v = view();
            v.shown = true;
            const a = on(v, 1);
            mousePress(v, a.x, a.y);
            mouseRelease(v, a.x, a.y);
            compare(behind.presses, 0);
            tryVerify(() => v.settled, 5000);
            mousePress(v, 400, 300);
            mouseRelease(v, 400, 300);
            compare(behind.presses, 1);
            v.destroy();
        }
    }
}
