import QtQuick
import QtTest
import "../modes/spiderman/lib/tether.js" as Tt

// Spider-Man's webs for panels and popups (modes/spiderman/lib/tether.js and
// the moves in modes/spiderman/hang/).
TestCase {
    name: "Tether"
    when: windowShown

    // ── maths ──

    // Lands with one springy overshoot, then rests exactly in place.
    function test_bounceOvershootsOnce() {
        compare(Tt.bounce(0), 0);
        compare(Tt.bounce(1), 1);
        let peak = 0, peakAt = 0, dips = 0, prev = 0, rising = true;
        for (let i = 1; i <= 100; i++) {
            const v = Tt.bounce(i / 100);
            if (v > peak) {
                peak = v;
                peakAt = i / 100;
            }
            if (rising && v < prev) {
                rising = false;
                dips++;
            } else if (!rising && v > prev + 1e-6) {
                rising = true;
            }
            prev = v;
        }
        verify(peak > 1.08 && peak < 1.16, "peak " + peak);
        verify(peakAt > 0.4 && peakAt < 0.75, "peak at " + peakAt);
        compare(dips, 1);
    }

    // Webs always hang from the top of the screen, even for a panel at the
    // bottom (the OSD, quick settings under a bottom bar).
    function test_strandTopIsScreenTop() {
        compare(Tt.strandTop({ x: 800, y: 900, w: 300, h: 64 }), { x: 950, y: 0 });
    }

    // Hung by one top corner, a panel rests with its middle straight below
    // that corner: the free side has dropped (gravity), never risen.
    function test_hangAngleWithGravity() {
        const w = 760, h = 520;
        const a = Tt.hangAngle(w, h, "right");
        fuzzyCompare(a, Math.atan(h / w) - Math.PI / 2, 1e-9);
        fuzzyCompare(a, -0.971, 0.002);
        // Turned about its top-right corner (x right, y down).
        const turn = (x, y) => ({ x: x * Math.cos(a) - y * Math.sin(a), y: x * Math.sin(a) + y * Math.cos(a) });
        const mid = turn(-w / 2, h / 2);
        fuzzyCompare(mid.x, 0, 1e-6);
        verify(mid.y > 0, "middle below the pivot");
        verify(turn(-w, h).y > 0, "free corner below the pivot");
        fuzzyCompare(Tt.hangAngle(w, h, "left"), -a, 1e-9);
    }

    // It swings past hanging straight, settles back, then falls away.
    function test_swingOffOvershoots() {
        const a = Tt.hangAngle(760, 520, "right");
        let least = 0;
        for (let p = 0.4; p <= 0.7; p += 0.01)
            least = Math.min(least, Tt.swingOff(p, 760, 520, "right", 1600).angle);
        verify(least < a - 0.05, "past " + a + ": " + least);
        compare(Tt.swingOff(0, 760, 520, "right", 1600).angle, 0);
        compare(Tt.swingOff(0.3, 760, 520, "right", 1600).dy, 0);
    }

    function test_swingOffFallsOffScreen() {
        verify(Tt.swingOff(1, 760, 520, "right", 1600).dy >= 1600);
    }

    // ── moves, asked with a made-up context ──

    readonly property var rest: ({ x: 1500, y: 60, w: 360, h: 400 })

    function ctx(extra) {
        return Object.assign({
            w: 1920, h: 1080, rest: rest, body: rest, side: -1, figure: false,
            reason: "", urgent: false, t0: 0, start: null, scale: 2,
            roles: null, rotate: false, tip: null, tipEnd: [], shot: [], burst: [],
            metric: n => ({ w: 30, h: 50, hx: 15, hy: 0 })
        }, extra ?? {});
    }

    readonly property var meta: ({ fall: "f", fire: ["s"], cling: "c", stand: "st", flip: ["f"], swing: ["c"], shoot: "s" })

    function move(name, props) {
        const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/hang/" + name + ".qml"));
        if (c.status !== Component.Ready)
            fail(c.errorString());
        return c.createObject(this, props ?? {});
    }

    // With him: a 300 ms windup while he drops in.
    function test_dropInWindupWithFigure() {
        const m = move("DropIn");
        compare(m.end(ctx({ figure: true, roles: meta })), 300);
        const p = m.pose(ctx({ figure: true, roles: meta }), 150);
        compare(p.role, "f");
        verify(p.target.dy < -rest.y - rest.h, "the panel is still above the screen");
        m.destroy();
    }

    function test_dropInSkippedWithout() {
        const m = move("DropIn");
        compare(m.end(ctx()), 0);
        m.destroy();
    }

    // However the panel bounces, its web ends on its top edge.
    function test_strandStaysOnPanel() {
        const m = move("PullIn");
        const c = ctx();
        for (const t of [0, 90, 200, 300, 449]) {
            const p = m.pose(c, t);
            const web = p.lines[0];
            compare(web.from, { x: rest.x + rest.w / 2, y: 0 });
            compare(web.to.y, rest.y + p.target.dy);
            compare(web.to.x, rest.x + rest.w / 2 + p.target.dx);
        }
        compare(m.pose(c, 450).target.dy, 0);
        m.destroy();
    }

    // Leaving, it's reeled up past the top of the screen.
    function test_reelUpLeavesScreen() {
        const m = move("ReelUp");
        const c = ctx({ start: { target: { dx: 0, dy: 0 } } });
        verify(m.pose(c, m.end(c)).target.dy <= -(rest.y + rest.h));
        m.destroy();
    }

    // With him, only his hand shows at the top; without him none.
    function test_yankPeeksOnlyWithFigure() {
        const m = move("Yank");
        const c = ctx({ figure: true, roles: meta, start: { target: { dx: 0, dy: 0 } } });
        compare(m.pose(c, 60).role, "c");
        compare(m.pose(ctx({ start: { target: { dx: 0, dy: 0 } } }), 60).role, "");
        m.destroy();
    }

    // RF2: the OSD held on a key: updates while it's up replay nothing.
    function test_osdUpdateKeepsHold() {
        const o = Qt.createQmlObject(`
            import QtQuick
            import QtQuick.Window
            import qs.core
            import "../modes/spiderman/hang"
            Window {
                visible: true
                width: 1000; height: 600
                property alias ch: ch
                property alias panel: panel
                Item {
                    x: 310; y: 456; width: 380; height: 64
                    Item { id: panel; width: 380; height: 64; property string label: "19%" }
                }
                Hang { id: ch; allowFigure: false; screenSize: Qt.size(1000, 600) }
            }`, this, "osd");
        o.ch.target = o.panel;
        o.ch.shown = true;
        tryVerify(() => !o.ch.running, 2000);
        const held = o.ch.pose;
        verify(held !== null && held.lines.length === 1, JSON.stringify(held));
        o.panel.label = "25%";
        o.ch.shown = true;
        wait(50);
        verify(!o.ch.running);
        compare(o.ch.pose, held);
        o.destroy();
    }

    // ── big panels ──

    // Settings drops in on two webs, one to each edge of the screen, just
    // under the bar.
    function test_pinDropWebsReachEdges() {
        const m = move("PinDrop");
        const c = ctx({ rest: { x: 580, y: 280, w: 760, h: 520 }, topInset: 36 });
        const p = m.pose(c, 300);
        compare(p.lines.length, 2);
        compare(p.lines[0].from, { x: 0, y: 36 });
        compare(p.lines[1].from, { x: 1920, y: 36 });
        compare(p.lines[0].to.y, 280 + p.target.dy);
        compare(p.lines[1].to.x, 580 + 760 + p.target.dx);
        compare(m.pose(c, 600).target.dy, 0);
        m.destroy();
    }

    // The cobweb is drawn in code and turns to face its corner.
    function test_cobwebDraws() {
        const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/hang/Cobweb.qml"));
        if (c.status !== Component.Ready)
            fail(c.errorString());
        const tl = c.createObject(this, { corner: "tl", size: 70 });
        const tr = c.createObject(this, { corner: "tr", size: 70 });
        verify(tl.path.length > 100);
        verify(tl.path !== tr.path, "mirrored for the other corner");
        tl.destroy();
        tr.destroy();
    }

    // ── notification bubbles ──

    // A click: the web stretches (the bubble pulled toward the screen
    // centre), snaps, and the bubble flies off its own side of the screen.
    function test_flickStretchesThenFlies() {
        const side = -1; // a bubble at the right: the centre is to its left
        const early = Tt.flick(0.2, side, 1920);
        verify(early.dx * side > 0, "pulled toward the centre: " + early.dx);
        verify(early.stretch > 0 && early.stretch < 1);
        const done = Tt.flick(1, side, 1920);
        verify(done.dx >= 1920, "off the right edge: " + done.dx);
        verify(done.dy < 0, "and up");
        verify(Math.abs(done.angle) > 0.3);
    }

    readonly property var bubble: ({ x: 1532, y: 8, w: 380, h: 90 })

    function test_bubbleExitByReason() {
        const o = Qt.createQmlObject(`
            import QtQuick
            import qs.core
            import "../modes/spiderman/hang"
            BubbleWeb {}`, this, "bubble");
        compare(o.exitFor("clicked"), o.flickMoves);
        compare(o.exitFor("cleared"), o.flickMoves);
        compare(o.exitFor("timeout"), o.exitMoves);
        compare(o.exitFor("closed"), o.exitMoves);
        o.destroy();
    }

    // RF3: a bubble that moves (one above it left) keeps its web on its top.
    function test_strandFollowsReflow() {
        const m = move("ShotDown");
        const at = ctx({ rest: bubble });
        const moved = ctx({ rest: Object.assign({}, bubble, { y: bubble.y + 50 }) });
        const a = m.pose(at, m.end(at)), b = m.pose(moved, m.end(moved));
        compare(b.lines[0].to.y - a.lines[0].to.y, 50);
        compare(a.lines[0].from, { x: bubble.x + bubble.w / 2, y: 0 });
        m.destroy();
    }

    // He clings to urgent bubbles only, on the side toward the screen centre.
    function test_clingOnlyUrgent() {
        const m = move("Cling");
        const urgent = ctx({ rest: bubble, urgent: true, figure: true, roles: meta });
        const p = m.pose(urgent, m.end(urgent));
        compare(p.role, "c");
        verify(p.x <= bubble.x + 1, "on the left (centre) side: " + p.x);
        const calm = ctx({ rest: bubble });
        compare(m.end(calm), 0);
        compare(m.pose(calm, 0).role, "");
        m.destroy();
    }

    // An urgent bubble reeled up (closed by its app): he goes up with it.
    function test_reelUpCarriesClinger() {
        const m = move("ReelUp");
        const c = ctx({ rest: bubble, start: { role: "c", by: "hand", x: 1532, y: 18, face: 1, target: { dx: 0, dy: 0 } } });
        const p = m.pose(c, 200);
        compare(p.role, "c");
        compare(p.y - 18, p.target.dy);
        m.destroy();
    }

    // ── turning around (Review Focus 1) ──

    // Reopened while it's being reeled up: it comes back down from where it
    // is, never jumping above the screen first.
    function test_hangReopenMidExitIsContinuous() {
        const o = Qt.createQmlObject(`
            import QtQuick
            import QtQuick.Window
            import qs.core
            import "../modes/spiderman/hang"
            Window {
                visible: true
                width: 1000; height: 600
                property alias ch: ch
                property alias panel: panel
                Item {
                    x: 600; y: 60; width: 360; height: 300
                    Item { id: panel; width: 360; height: 300 }
                }
                Hang { id: ch; allowFigure: false; screenSize: Qt.size(1000, 600) }
            }`, this, "reopen");
        o.ch.target = o.panel;
        o.ch.shown = true;
        tryVerify(() => !o.ch.running, 2000);
        o.ch.shown = false;
        wait(150);
        const y = o.panel.y;
        verify(y < -5, "on its way up: " + y);
        o.ch.shown = true;
        verify(Math.abs(o.panel.y - y) < 40, "no jump: " + y + " -> " + o.panel.y);
        tryVerify(() => !o.ch.running, 2000);
        compare(o.panel.y, 0);
        o.destroy();
    }

    function test_dropInCarriesStart() {
        const m = move("DropIn");
        const c = ctx({ start: { target: { dx: 0, dy: -120, angle: 0, px: 0, py: 0 } } });
        compare(m.end(c), 0);
        compare(m.pose(c, 0).target.dy, -120);
        m.destroy();
    }

    // Closed while still dropping in: it swings off from where it was.
    function test_swingOffStartsWhereItIs() {
        const m = move("SwingOff");
        const r = { x: 580, y: 280, w: 760, h: 520 };
        const c = ctx({ rest: r, body: r, topInset: 36, start: { target: { dx: 0, dy: -300, angle: 0, px: 0, py: 0 } } });
        fuzzyCompare(m.pose(c, 0).target.dy, -300, 1);
        verify(m.pose(c, 990).target.dy > 1000);
        m.destroy();
    }

    function test_flickStartsWhereItIs() {
        const m = move("Flick");
        const c = ctx({ rest: bubble, start: { role: "", target: { dx: 0, dy: -60, angle: 0, px: 0, py: 0 } } });
        fuzzyCompare(m.pose(c, 0).target.dy, -60, 1);
        m.destroy();
    }

    // Reopened mid-swing: it turns back upright as it settles, not at once.
    function test_pinDropUnturns() {
        const m = move("PinDrop");
        const r = { x: 580, y: 280, w: 760, h: 520 };
        const c = ctx({ rest: r, topInset: 36, start: { target: { dx: 0, dy: 0, angle: -0.9, px: 760, py: 0 } } });
        const p0 = m.pose(c, 0);
        fuzzyCompare(p0.target.angle, -0.9, 0.01);
        compare(p0.target.px, 760);
        // Its right web still meets the turned corner (the pivot).
        fuzzyCompare(p0.lines[1].to.x, r.x + r.w, 0.5);
        fuzzyCompare(p0.lines[1].to.y, r.y, 0.5);
        compare(m.pose(c, 600).target.angle, 0);
        m.destroy();
    }

    // ── the system monitor's entrance ──

    readonly property var full: ({ x: 0, y: 0, w: 1920, h: 1080 })
    readonly property var under: ({ x: 0, y: 36, w: 1920, h: 1044 })

    function topIn(p) {
        return under.y + p.target.dy >= 0;
    }

    // He falls ahead of it; it never stops for him; he fires the moment its
    // top comes onto the screen.
    function test_fallAndShootFiresAsTopEnters() {
        const m = move("FallAndShoot");
        const c = ctx({ rest: full, body: under, figure: true, roles: meta, shot: ["p0", "p1"], burst: ["b0"] });
        let lastDy = -1e9, firedAt = -1, enteredAt = -1, heIn = -1, itIn = -1;
        for (let t = 0; t <= m.end(c); t += 5) {
            const p = m.pose(c, t);
            if (heIn < 0 && p.role !== "" && p.y > 0)
                heIn = t;
            if (itIn < 0 && under.y + p.target.dy + under.h > 0)
                itIn = t;
            if (enteredAt < 0 && topIn(p))
                enteredAt = t;
            if (enteredAt < 0) {
                verify(p.target.dy >= lastDy, "keeps falling at " + t);
                verify(p.splats.length === 0, "no shot before the top is in, t " + t);
            }
            if (firedAt < 0 && p.splats.some(sp => sp.name === "p0" || sp.name === "p1"))
                firedAt = t;
            lastDy = p.target.dy;
        }
        verify(enteredAt > 0, "the top came in");
        verify(heIn >= 0 && heIn < itIn, "he's on screen first: " + heIn + " vs " + itIn);
        verify(firedAt >= enteredAt && firedAt <= enteredAt + 10, "fired at " + firedAt + ", top in at " + enteredAt);
        const done = m.pose(c, m.end(c));
        compare(done.target.dy, 0);
        compare(done.cobwebs.length, 2);
        compare(done.cobwebs[0].t, 1);
        compare(done.role, "");
        m.destroy();
    }

    // RF5: no projectile frames (Luka) or no figure: the cobwebs still form.
    function test_fallAndShootWithoutShots() {
        const m = move("FallAndShoot");
        for (const extra of [{ figure: true, roles: meta, shot: [], burst: [] }, { figure: false }]) {
            const c = ctx(Object.assign({ rest: full, body: under }, extra));
            for (let t = 0; t <= m.end(c); t += 20)
                for (const sp of m.pose(c, t).splats)
                    verify(sp.name, "no nameless splats");
            const done = m.pose(c, m.end(c));
            compare(done.cobwebs.length, 2);
            compare(done.cobwebs[1].x, 1920);
            compare(done.cobwebs[0].y, 36);
        }
        m.destroy();
    }

    // ── Settings closing ──

    readonly property var settings: ({ x: 580, y: 280, w: 760, h: 520 })

    // It swings on its remaining web, which swings with it (the web's length
    // stays, its far end stays on the screen edge).
    function test_settingsSwingsOnItsWeb() {
        const m = move("SwingOff");
        const c = ctx({ rest: settings, body: settings, topInset: 36 });
        const anchor = { x: 1920, y: 36 };
        const len = Math.hypot(1340 - 1920, 280 - 36);
        let moved = false;
        for (const t of [0, 150, 300, 450, 600]) {
            const p = m.pose(c, t);
            const web = p.lines.find(l => l.from.x === anchor.x && l.from.y === anchor.y && l.alpha > 0.9);
            verify(web !== undefined, "the holding web at " + t);
            fuzzyCompare(Math.hypot(web.to.x - anchor.x, web.to.y - anchor.y), len, 1);
            const corner = Tt.turnPoint(settings, p.target, settings.w, 0);
            fuzzyCompare(corner.x, web.to.x, 1);
            fuzzyCompare(corner.y, web.to.y, 1);
            if (Math.abs(web.to.x - 1340) > 50)
                moved = true;
        }
        verify(moved, "the corner swings under the anchor");
        m.destroy();
    }

    // The cut web dangles from its anchor, shorter, and fades away.
    function test_cutWebDangles() {
        const m = move("SwingOff");
        const c = ctx({ rest: settings, body: settings, topInset: 36 });
        const p = m.pose(c, 300);
        const cut = p.lines.find(l => l.from.x === 0 && l.from.y === 36);
        verify(cut !== undefined, "still there at 300 ms");
        verify(cut.alpha > 0 && cut.alpha < 1);
        verify(cut.to.y > 36, "hanging down");
        verify(Math.hypot(cut.to.x, cut.to.y - 36) < Math.hypot(580, 280 - 36), "shorter than it was");
        verify(!m.pose(c, 999).lines.some(l => l.from.x === 0 && l.alpha > 0.05), "gone by the end");
        m.destroy();
    }

    // ── the flick with him ──

    // He pops in at the bubble's near edge of the screen, webs it, and yanks
    // it toward him and off the screen.
    function test_flickWithSpideyFromEdge() {
        const m = move("Flick");
        const c = ctx({ rest: bubble, side: -1, figure: true, roles: meta, start: { role: "", target: { dx: 0, dy: 0 } } });
        const early = m.pose(c, 40);
        verify(early.role !== "", "he's there");
        verify(early.x > 1920 - 200, "at the right edge: " + early.x);
        const mid = m.pose(c, Math.round(m.end(c) * 0.45));
        verify(mid.lines.some(l => Math.abs(l.to.x - (bubble.x + bubble.w / 2 + mid.target.dx)) < 40), "a web to the bubble");
        const done = m.pose(c, m.end(c));
        verify(bubble.x + done.target.dx > 1920, "pulled off the right edge");
        m.destroy();
    }
}
