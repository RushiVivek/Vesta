import QtQuick
import QtTest
import qs.core
import "../components/visitor"
import "../components/visitor/lib/visit.js" as V

// The visitor (components/visitor): when it may come, and the player.
TestCase {
    name: "Visitor"
    when: windowShown

    readonly property var clear: ({
        hasVisitor: true, hasHang: true, reduceMotion: false, chance: 0.1,
        busy: false, idle: false, fullscreen: false, switching: false
    })

    function with_(k, v) {
        const s = Object.assign({}, clear);
        s[k] = v;
        return s;
    }

    function test_canVisitAllClear() {
        verify(V.canVisit(clear));
    }

    function test_canVisitBlocks() {
        const blockers = [["hasVisitor", false], ["hasHang", false], ["reduceMotion", true],
                          ["chance", 0], ["busy", true], ["idle", true],
                          ["fullscreen", true], ["switching", true]];
        for (const [k, v] of blockers)
            verify(!V.canVisit(with_(k, v)), k);
    }

    // A pack without hanging frames (Luka, or nothing built) never visits.
    function test_canVisitNeedsHangRole() {
        verify(!V.canVisit(with_("hasHang", false)));
    }

    function test_chanceOf() {
        compare(V.chanceOf(0.9), 0.5);
        compare(V.chanceOf(-1), 0);
        compare(V.chanceOf("x"), 0.1);
        compare(V.chanceOf(undefined), 0.1);
        compare(V.chanceOf(0.2), 0.2);
    }

    // The visit plays on the monitor focused at the roll, or nowhere.
    function test_visitPicksOneScreen() {
        compare(V.screenFor(["DP-1", "HDMI-A-1"], "HDMI-A-1"), "HDMI-A-1");
        compare(V.screenFor(["DP-1"], "gone"), "");
        compare(V.screenFor([], ""), "");
    }

    // ── the player, with stub moves: A drops 100 ms, B (the last) leaves ──

    Component {
        id: playerC
        Visitor {
            width: 1000; height: 600
            topInset: 40
            speed: 1
            moveComponents: [
                Component { SpriteMove {
                    duration: 100
                    function pose(c, t) {
                        return { role: "", by: "top", x: c.x, y: c.topInset + (t - c.t0), angle: 0, alpha: 1 };
                    }
                } },
                Component { SpriteMove {
                    duration: 50
                    function pose(c, t) {
                        return { role: "", by: "top", x: c.x, y: -100, angle: 0, alpha: 1, from: c.start };
                    }
                } }
            ]
        }
    }

    function player(props) {
        const p = createTemporaryObject(playerC, this, props ?? {});
        verify(p);
        return p;
    }

    function test_startMakesBusy() {
        const p = player();
        verify(!p.busy);
        p.start(300);
        verify(p.busy);
        compare(p.pose.x, 300);
        compare(p.children[0].y, 40);
    }

    function test_busyEndsAfterMoves() {
        const p = player();
        p.start(300);
        tryCompare(p, "busy", false, 300);
        compare(p.pose, null);
    }

    function test_forceWhileBusyIgnored() {
        const p = player();
        p.start(300);
        wait(20);
        p.start(800);
        compare(p.pose.x, 300);
    }

    // A switch mid-visit: he leaves at once, from where he is.
    function test_leaveJumpsToLastMove() {
        const p = player();
        p.start(300);
        wait(30);
        p.leave();
        compare(p.pose.y, -100);
        verify(p.pose.from !== null);
        tryCompare(p, "busy", false, 120);
    }

    // The mode changes mid-visit: that visit ends (nothing stays busy).
    function test_newMovesEndVisit() {
        const p = player();
        p.start(300);
        verify(p.busy);
        p.moveComponents = [];
        verify(!p.busy);
        compare(p.pose, null);
    }

    function test_topInsetZeroHangsAtEdge() {
        const p = player({ topInset: 0 });
        p.start(500);
        compare(p.children[0].y, 0);
        // A bar moved mid-visit: the visit carries on.
        p.topInset = 40;
        compare(p.children[0].y, 40);
        tryCompare(p, "busy", false, 300);
    }
}
