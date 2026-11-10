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
}
