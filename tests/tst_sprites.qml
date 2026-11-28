import QtQuick
import QtTest
import "../core/lib/sprites.js" as Sp
import qs.core
import "../modes/spiderman/moves"

// The sprite engine's rules (core/lib/sprites.js).
TestCase {
    name: "Sprites"

    readonly property var index: ({ packs: [
        { id: "cosmic", skins: [{ id: "default" }, { id: "red" }] },
        { id: "luka", skins: [{ id: "default" }] }
    ] })

    // A missing or misspelt choice falls back to the first pack / skin.
    function test_pickFigure() {
        compare(Sp.pickFigure(index, "luka", "x"), { pack: "luka", skin: "default" });
        compare(Sp.pickFigure(index, "gone", "red"), { pack: "cosmic", skin: "red" });
        compare(Sp.pickFigure(index, "", ""), { pack: "cosmic", skin: "default" });
        compare(Sp.pickFigure(null, "cosmic", "red"), null);
        compare(Sp.pickFigure({ packs: [] }, "cosmic", "red"), null);
        compare(Sp.pickFigure({ packs: [{ id: "x", skins: [] }] }, "x", ""), null);
    }

    // Where a frame lands on screen: held by the hand (hx, hy), mirrored
    // when facing left; by the feet or the top end too.
    function test_figureSpan() {
        const m = { w: 40, h: 60, hx: 10, hy: 5, tx: 20 };
        compare(Sp.figureSpan({ x: 100, y: 50, face: 1, by: "hand" }, m, 2), { x: 80, y: 40, w: 80, h: 120 });
        compare(Sp.figureSpan({ x: 100, y: 50, face: -1, by: "hand" }, m, 2), { x: 40, y: 40, w: 80, h: 120 });
        compare(Sp.figureSpan({ x: 100, y: 50, face: 1, by: "feet" }, m, 1), { x: 80, y: -10, w: 40, h: 60 });
        compare(Sp.figureSpan({ x: 100, y: 50, face: 1, by: "top" }, m, 1), { x: 80, y: 50, w: 40, h: 60 });
    }

    // How far a figure eats into a rect from its left or right edge (the
    // text in an urgent bubble keeps clear of him).
    function test_edgeCover() {
        const r = { x: 100, y: 100, w: 300, h: 80 };
        compare(Sp.edgeCover(r, { x: 340, y: 90, w: 100, h: 120 }), { left: 0, right: 60 });
        compare(Sp.edgeCover(r, { x: 60, y: 90, w: 100, h: 120 }), { left: 60, right: 0 });
        compare(Sp.edgeCover(r, { x: 340, y: 300, w: 100, h: 120 }), { left: 0, right: 0 }, "below it");
        compare(Sp.edgeCover(r, { x: 450, y: 90, w: 50, h: 50 }), { left: 0, right: 0 }, "beside it");
        compare(Sp.edgeCover(r, null), { left: 0, right: 0 });
    }

    function test_seamX() {
        // Going right, the incoming workspace's left edge; left, its right edge.
        compare(Sp.seamX(1, 1, 0, 1000), 1000);
        compare(Sp.seamX(1, 1, 0.25, 1000), 750);
        compare(Sp.seamX(-1, -1, 0, 1000), 0);
        compare(Sp.seamX(-1, -1, -0.5, 1000), 500);
    }

    function test_frameAt() {
        compare(Sp.frameAt(["a", "b", "c", "d"], 0), "a");
        compare(Sp.frameAt(["a", "b", "c", "d"], 0.5), "c");
        compare(Sp.frameAt(["a", "b", "c", "d"], 1), "d");
        compare(Sp.frameAt(["a"], 7), "a");
        compare(Sp.frameAt([], 0.5), "");
    }

    // Standing 130 px tall at 1x on a 1080 px screen, in quarter steps.
    function test_scaleFor() {
        compare(Sp.scaleFor(65, 1, 1080), 2);
        compare(Sp.scaleFor(65, 1.5, 1080), 3);
        compare(Sp.scaleFor(70, 1, 1080), 1.75);
        compare(Sp.scaleFor(65, 1, 540), 1);
        compare(Sp.scaleFor(400, 1, 540), 0.5);
    }

    function test_bezier() {
        const c = [0.5, 0, 0.3, 1.12];
        compare(Sp.bezier(c, 0), 0);
        fuzzyCompare(Sp.bezier(c, 1), 1, 0.001);
        let peak = 0;
        for (let x = 0; x <= 1; x += 0.01)
            peak = Math.max(peak, Sp.bezier(c, x));
        verify(peak > 1.005, "overshoots: " + peak);
        verify(Sp.bezier(c, 0.2) < 0.1, "slow start");
    }

    // ── stepping a list of moves (Sp.advance) ──

    // A move as the engine sees it: ends `d` after it starts, pose = time.
    function move(d) {
        return { end: c => c.t0 + d, pose: (c, t) => ({ x: t, from: c.start ? c.start.x : -1 }) };
    }

    function stepper(moves) {
        const state = { i: 0, mt0: 0, start: null, end: 0 };
        state.end = moves[0].end({ t0: 0, start: null });
        return state;
    }

    function ctxAt(mt0, start) {
        return { t0: mt0, start: start };
    }

    function test_advanceWalksMoves() {
        const moves = [move(100), move(50)];
        const st = stepper(moves);
        let r = Sp.advance(moves, st, 120, ctxAt);
        compare(st.i, 1);
        compare(r.ended.length, 1);
        compare(r.done, false);
        compare(r.pose.x, 120);
        r = Sp.advance(moves, st, 200, ctxAt);
        compare(r.done, true);
        compare(r.pose, null);
        compare(r.ended.length, 1);
    }

    // The next move starts from where the last one ended.
    function test_advanceStartsFromEndPose() {
        const moves = [move(100), move(50)];
        const st = stepper(moves);
        const r = Sp.advance(moves, st, 110, ctxAt);
        compare(r.pose.from, 100);
    }

    function test_advanceSkipsZeroLength() {
        const moves = [move(0), move(50)];
        const st = stepper(moves);
        const r = Sp.advance(moves, st, 0, ctxAt);
        compare(st.i, 1);
        compare(r.ended.length, 1);
        compare(r.pose.from, 0);
    }

    // by: "top": (x, y) is the frame's topmost visible pixel (tx, 0), the
    // end of a hanging figure's web; without tx, the top centre.
    function test_figureByTop() {
        const f = Qt.createQmlObject(`
            import QtQuick
            import qs.core
            SpriteFigure {
                source: "x.png"; pixel: 2
                metric: ({ w: 20, h: 40, hx: 3, hy: 5, tx: 7 })
                pose: ({ by: "top", x: 100, y: 50 })
            }`, this, "figure");
        const img = f.children[0].children[0];
        compare(img.mapToItem(null, 0, 0).x - this.mapToItem(null, 0, 0).x, 100 - 14);
        compare(img.mapToItem(null, 0, 0).y - this.mapToItem(null, 0, 0).y, 50);
        f.metric = { w: 20, h: 40, hx: 3, hy: 5 };
        compare(img.mapToItem(null, 0, 0).x - this.mapToItem(null, 0, 0).x, 100 - 20);
        f.destroy();
    }

    // ── the thwip ──

    Component {
        id: webShot
        WebShot {}
    }

    function shotContext() {
        return {
            w: 1000, h: 540, dir: 1, ground: 500, anchorY: 0, scale: 1, t0: 1000,
            start: null, roles: { shoot: "s", swing: ["w"] }, tip: "",
            metric: () => ({ w: 24, h: 48 }), seam: () => 500
        };
    }

    // Every web shot of the swing thwips, quick (chained) ones too, without
    // the 1.5 s gap: back-to-back switches each get theirs. Only the full
    // shot shows the word.
    function test_webShotThwips() {
        const shot = webShot.createObject(this);
        const c = shotContext();
        compare(shot.pose(c, c.t0 + 10).sound, { name: "thwip", at: c.t0, cooldownMs: 0 });
        verify(shot.pose(c, c.t0 + 10).word !== null);
        shot.quick = true;
        compare(shot.pose(c, c.t0 + 10).sound, { name: "thwip", at: c.t0, cooldownMs: 0 });
        compare(shot.pose(c, c.t0 + 10).word, null);
        shot.destroy();
    }

    function shotPose(sound) {
        return { role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, sound: sound };
    }

    // The layer plays a pose's sound once per shot (`at`), however many
    // frames the shot lasts, and again for the next shot.
    function test_layerPlaysPoseSound() {
        const layer = Qt.createQmlObject("import QtQuick; import qs.core; SpriteLayer {}", this, "layer");
        Sounds.played = [];
        Sounds.cooldowns = [];
        layer.pose = shotPose({ name: "thwip", at: 100, cooldownMs: 0 });
        layer.pose = shotPose({ name: "thwip", at: 100, cooldownMs: 0 });
        compare(Sounds.played, ["thwip"]);
        compare(Sounds.cooldowns, [0]);
        layer.pose = shotPose(undefined);
        layer.pose = shotPose({ name: "thwip", at: 400, cooldownMs: 0 });
        compare(Sounds.played, ["thwip", "thwip"]);
        layer.pose = null;
        compare(Sounds.played, ["thwip", "thwip"]);
        layer.destroy();
    }

    // A new swing starts its clock at 0 again, so its shot has the same `at`
    // as the last one: after poses without a sound (he landed, ran in), it
    // still plays.
    function test_layerPlaysSameAtAfterABreak() {
        const layer = Qt.createQmlObject("import QtQuick; import qs.core; SpriteLayer {}", this, "layer");
        Sounds.played = [];
        layer.pose = shotPose({ name: "thwip", at: 300, cooldownMs: 0 });
        layer.pose = shotPose(undefined);
        layer.pose = null;
        layer.pose = shotPose(undefined);
        layer.pose = shotPose({ name: "thwip", at: 300, cooldownMs: 0 });
        compare(Sounds.played, ["thwip", "thwip"]);
        layer.destroy();
    }

    // ── the engine (SpriteSwitch) with test moves, no figure data ──

    function engine() {
        return Qt.createQmlObject(`
            import QtQuick
            import qs.core
            SpriteSwitch {
                width: 1000; height: 540; ms: 500; speed: 1
                leadSequence: [
                    Component { SpriteMove { fires: true; duration: 100 } },
                    Component { SpriteMove {
                        duration: 200
                        function pose(c, t) { return { role: "", by: "hand", x: t, y: 1, angle: 0, alpha: 1 }; }
                    } }
                ]
                chainSequence: [
                    Component { SpriteMove {
                        property var seenStart: null
                        duration: 200
                        function pose(c, t) { if (seenStart === null) seenStart = c.start; return c.start; }
                    } }
                ]
            }`, this, "engine");
    }

    function spy(target) {
        const s = Qt.createQmlObject("import QtTest; SignalSpy { signalName: 'fired' }", this);
        s.target = target;
        return s;
    }

    function test_leadFiresOnceAtFiresMove() {
        const e = engine(), sp = spy(e);
        e.lead(1);
        verify(e.busy);
        wait(60);
        compare(sp.count, 0);
        tryCompare(sp, "count", 1, 200);
        wait(300);
        compare(sp.count, 1);
        e.destroy();
    }

    function test_followNeverFires() {
        const e = engine(), sp = spy(e);
        e.follow(1);
        verify(e.busy);
        tryCompare(e, "busy", false, 1000);
        compare(sp.count, 0);
        e.destroy();
    }

    function test_busyEndsAfterLastMove() {
        const e = engine();
        e.lead(1);
        tryCompare(e, "busy", false, 600);
        compare(e.pose, null);
        e.destroy();
    }

    // A quick press mid-move: the chain starts from where he is.
    function test_chainRestartsFromPose() {
        const e = engine();
        e.lead(1);
        wait(160);
        const here = e.pose;
        verify(here !== null && here.x > 0, JSON.stringify(here));
        e.follow(-1);
        wait(40);
        verify(e.busy);
        const seen = e.chainMoves[0].seenStart;
        verify(seen !== null && Math.abs(seen.x - here.x) < 40, JSON.stringify(seen) + " vs " + JSON.stringify(here));
        tryCompare(e, "busy", false, 600);
        e.destroy();
    }

    // A new lead while one still winds up sends the first switch at once.
    function test_newLeadFlushesWindup() {
        const e = engine(), sp = spy(e);
        e.lead(1);
        wait(40);
        e.lead(1);
        compare(sp.count, 1);
        tryCompare(sp, "count", 2, 200);
        e.destroy();
    }
}
