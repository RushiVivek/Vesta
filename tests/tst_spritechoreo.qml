import QtQuick
import QtTest

// SpriteChoreography: a mode's moves for one panel or popup.
TestCase {
    name: "SpriteChoreography"
    when: windowShown

    // A panel at rest at (100, 200) on a 1000×600 screen, the choreography
    // with stub moves: enter is 100 ms then 50 ms, each pose saying when it
    // was asked and where it started; the second move drops the panel 40 px
    // above rest. Exit is one 80 ms move.
    function make(extra) {
        return Qt.createQmlObject(`
            import QtQuick
            import QtQuick.Window
            import qs.core
            Window {
                visible: true
                width: 1000; height: 600
                property alias ch: ch
                property alias panel: panel
                property alias host: host
                Item {
                    id: host
                    x: 100; y: 200; width: 300; height: 150
                    Item { id: panel; width: 300; height: 150; visible: false }
                }
                SpriteChoreography {
                    id: ch
                    screenSize: Qt.size(1000, 600)
                    ${extra ?? ""}
                    enterSequence: [
                        Component { SpriteMove {
                            duration: 100
                            function pose(c, t) { return { role: "", x: t, y: 0, from: c.start, rest: c.rest, figure: c.figure, lines: [], splats: [], target: { dx: 0, dy: 0, angle: 0, px: 0, py: 0 } }; }
                        } },
                        Component { SpriteMove {
                            duration: 50
                            function pose(c, t) { return { role: "", x: t, y: 0, from: c.start, rest: c.rest, lines: [], splats: [], target: { dx: 0, dy: -40, angle: 0, px: 0, py: 0 } }; }
                        } }
                    ]
                    exitSequence: [
                        Component { SpriteMove {
                            duration: 80
                            function pose(c, t) { return { role: "", x: -t, y: 0, from: c.start, exit: "plain", lines: [], splats: [] }; }
                        } }
                    ]
                }
            }`, this, "choreo");
    }

    function start(o) {
        o.ch.target = o.panel;
        o.ch.shown = true;
    }

    function test_holdsAfterEnter() {
        const o = make();
        start(o);
        verify(o.panel.visible, "visible from the first step");
        tryVerify(() => !o.ch.running, 1000);
        verify(o.ch.pose !== null, "the last pose is held");
        compare(o.panel.y, -40);
        verify(o.panel.visible);
        o.destroy();
    }

    function test_exitHidesAtEnd() {
        const o = make();
        start(o);
        tryVerify(() => !o.ch.running, 1000);
        o.ch.shown = false;
        verify(o.panel.visible, "still visible while leaving");
        compare(o.ch.pose.exit, "plain");
        tryVerify(() => !o.ch.busy, 1000);
        verify(!o.panel.visible);
        compare(o.ch.pose, null);
        o.destroy();
    }

    // RF1: closed halfway in, it turns around from where it is.
    function test_reverseMidEnter() {
        const o = make();
        start(o);
        wait(50);
        const here = o.ch.pose;
        verify(here !== null && here.from === null, "still in the first move");
        o.ch.shown = false;
        compare(o.ch.pose.exit, "plain");
        verify(o.ch.pose.from !== null && Math.abs(o.ch.pose.from.x - here.x) < 40, JSON.stringify(o.ch.pose.from) + " vs " + JSON.stringify(here));
        verify(o.panel.visible);
        o.destroy();
    }

    function test_exitForReason() {
        const o = make(`
            readonly property var flickMoves: [Qt.createQmlObject('import qs.core; SpriteMove { duration: 60; function pose(c, t) { return { role: "", x: 0, y: 0, exit: "flick", lines: [], splats: [] }; } }', ch)]
            function exitFor(reason) { return reason === "clicked" ? flickMoves : exitMoves; }`);
        start(o);
        tryVerify(() => !o.ch.running, 1000);
        o.ch.reason = "clicked";
        o.ch.shown = false;
        compare(o.ch.pose.exit, "flick");
        o.destroy();
    }

    // The pose moves the panel: there's no other animation to drift from.
    function test_targetApplied() {
        const o = make();
        start(o);
        tryVerify(() => o.panel.y === -40, 1000);
        o.destroy();
    }

    // Its place on screen, read fresh: a popup that moves keeps its web.
    function test_restFollowsHost() {
        const o = make();
        start(o);
        tryVerify(() => !o.ch.running, 1000);
        compare(o.ch.pose.rest, { x: 100, y: 200, w: 300, h: 150 });
        o.host.y = 260;
        compare(o.ch.pose.rest.y, 260);
        o.destroy();
    }

    function test_noFigureWithoutMeta() {
        const o = make();
        start(o);
        compare(o.ch.pose.figure, false);
        o.destroy();
    }

    function test_chance() {
        const meta = { frames: { st: { w: 20, h: 40, hx: 10, hy: 0 } }, roles: { stand: "st" } };
        const never = make("chance: 0");
        never.ch.packMeta = meta;
        start(never);
        compare(never.ch.pose.figure, false);
        never.destroy();
        const urgent = make("chance: 0; urgent: true");
        urgent.ch.packMeta = meta;
        start(urgent);
        compare(urgent.ch.pose.figure, true);
        urgent.destroy();
        const always = make("chance: 1");
        always.ch.packMeta = meta;
        start(always);
        compare(always.ch.pose.figure, true);
        always.destroy();
        const off = make("chance: 1; allowFigure: false");
        off.ch.packMeta = meta;
        start(off);
        compare(off.ch.pose.figure, false);
        off.destroy();
    }

    // Its place read again when anything it sits in moves (a list anchored
    // to the bottom moves as a whole when a row arrives).
    function test_restFollowsAncestors() {
        const o = Qt.createQmlObject(`
            import QtQuick
            import QtQuick.Window
            import qs.core
            Window {
                visible: true
                width: 1000; height: 600
                property alias ch: ch
                property alias panel: panel
                property alias outer: outer
                Item {
                    id: outer
                    y: 100
                    Item {
                        Item {
                            x: 100; y: 200; width: 300; height: 150
                            Item { id: panel; width: 300; height: 150 }
                        }
                    }
                }
                SpriteChoreography {
                    id: ch
                    screenSize: Qt.size(1000, 600)
                    enterSequence: [Component { SpriteMove { duration: 10; function pose(c, t) { return { role: "", rest: c.rest, lines: [], splats: [] }; } } }]
                }
            }`, this, "deep");
        o.ch.target = o.panel;
        o.ch.shown = true;
        tryVerify(() => !o.ch.running, 1000);
        compare(o.ch.pose.rest.y, 300);
        o.outer.y = 160;
        compare(o.ch.pose.rest.y, 360);
        o.destroy();
    }

    // Webs keep their items from frame to frame (no rebuilding).
    function test_layerKeepsDelegates() {
        const l = Qt.createQmlObject(`
            import QtQuick
            import qs.core
            SpriteLayer {}`, this, "layer");
        l.pose = { role: "", lines: [{ from: { x: 0, y: 0 }, to: { x: 10, y: 10 }, alpha: 1 }], splats: [] };
        const first = l.lineAt(0);
        verify(first !== null);
        l.pose = { role: "", lines: [{ from: { x: 0, y: 0 }, to: { x: 20, y: 30 }, alpha: 1 }], splats: [] };
        verify(l.lineAt(0) === first, "the same item, moved");
        compare(first.to, Qt.point(20, 30));
        l.destroy();
    }

    // Bubbles draw their webs under the bubbles (a lower bubble's web
    // passes behind the ones above it).
    function test_layerUnderWhenAsked() {
        const o = make("layerZ: -1");
        start(o);
        compare(o.ch.drawing.z, -1);
        compare(o.ch.figureDrawing, o.ch.drawing, "the figure goes with its webs by default");
        o.destroy();
    }

    // A figure on the panel's right edge says how far in he reaches (in
    // the screen px the pose is in); none without one.
    function test_coverFromFigure() {
        const o = make(`packMeta: ({ roles: { stand: "s" }, frames: { s: { w: 20, h: 48, hx: 5, hy: 0 } } })`);
        start(o);
        compare(o.ch.cover, { left: 0, right: 0 });
        const p = o.ch.pixel;
        // Hand on the top right corner (400, 200), facing left: he reaches
        // 15 sprite px back into the panel.
        o.ch.pose = { role: "s", x: 400, y: 200, face: -1, by: "hand", lines: [], splats: [] };
        compare(o.ch.cover, { left: 0, right: 15 * p });
        // Moved with the panel (target offset): still on it.
        o.ch.pose = { role: "s", x: 400, y: 160, face: -1, by: "hand", lines: [], splats: [], target: { dx: 0, dy: -40 } };
        compare(o.ch.cover, { left: 0, right: 15 * p });
        o.ch.pose = { role: "", x: 400, y: 200, lines: [], splats: [] };
        compare(o.ch.cover, { left: 0, right: 0 });
        o.destroy();
    }

    // But the figure can sit over the bubbles while their webs stay under
    // (clinging to an urgent one's side, he was half hidden behind it).
    function test_figureOverWhenAsked() {
        const o = make("layerZ: -1; figureZ: 1000");
        start(o);
        compare(o.ch.drawing.z, -1);
        compare(o.ch.figureDrawing.z, 1000);
        compare(o.ch.figureDrawing.parent, o.ch.drawing.parent, "same coordinates as the webs");
        verify(o.ch.drawing.figureItem.parent === o.ch.figureDrawing, "the figure is drawn there");
        o.destroy();
    }
}
