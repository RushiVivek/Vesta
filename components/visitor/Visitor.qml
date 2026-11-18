import QtQuick
import qs.core
import "../../core/lib/sprites.js" as Sp

// Plays a mode's visit (ModeDef.visitor: SpriteMove components, in order)
// on one screen and draws it with SpriteLayer, clipped to below the bar so
// he drops out of it. The item is the screen (the window covers it).
//
// The move context `c`: w, h (the screen), topInset (where the free screen
// starts: under a top bar, else 0), x (this visit's web), scale (screen px
// per sprite px), roles, rotate, metric(n) ({ w, h, hx, hy, tx }), t0 (when
// this move started) and start (the pose then; null at the very start).
// Times are ms from the start of the visit, at Motion speed.
Item {
    id: root

    property list<Component> moveComponents
    property string packDir: ""
    property var packMeta: null
    // The Size setting (1..2) and Motion speed (0.5..2).
    property real size: 1
    property real speed: 1
    property real topInset: 0

    // The moves, made once: they keep no state between visits.
    readonly property var moves: moveComponents.map(c => c.createObject(root))

    // The visit playing (Sp.advance's stepping state plus its x), or null.
    property var seg: null
    readonly property bool busy: seg !== null
    // The current pose (see SpriteMove), null when nothing is drawn.
    property var pose: null

    readonly property real pixel: Sp.scaleFor(packMeta?.frames?.[packMeta?.roles?.stand]?.h ?? 48, size, height)

    // ms since the visit started, at Motion speed.
    property real clock: 0

    function metric(name: string): var {
        return packMeta?.frames?.[name] ?? { w: 24, h: 48, hx: 12, hy: 0 };
    }

    function ctx(s: var, t0: real, start: var): var {
        return {
            w: width, h: height, topInset: topInset, x: s.x,
            scale: pixel,
            roles: packMeta?.roles ?? null, rotate: packMeta?.rotate ?? false,
            metric: n => root.metric(n),
            t0: t0, start: start
        };
    }

    // Starts a visit with the web at x. Nothing while one plays (or with no
    // moves); returns whether it started.
    function start(x: real): bool {
        if (busy || moves.length === 0)
            return false;
        const s = { x: x, i: 0, mt0: 0, start: null };
        s.end = moves[0].end(ctx(s, 0, null));
        clock = 0;
        seg = s;
        tick.restart();
        step();
        return true;
    }

    // He leaves now: the last move plays from where he is.
    function leave() {
        const s = seg;
        const last = moves.length - 1;
        if (!s || s.i >= last)
            return;
        s.i = last;
        s.mt0 = clock;
        s.start = pose;
        s.end = moves[last].end(ctx(s, clock, pose));
        step();
    }

    function step() {
        const s = seg;
        if (!s)
            return;
        const r = Sp.advance(moves, s, clock, (mt0, start) => ctx(s, mt0, start));
        if (r.done) {
            stop();
            return;
        }
        pose = r.pose;
    }

    function stop() {
        tick.stop();
        pose = null;
        seg = null;
    }

    onClockChanged: step()
    // Another mode's moves: a visit made of the old ones just ends.
    onMovesChanged: stop()

    // Drives the clock, at Motion speed.
    NumberAnimation {
        id: tick
        target: root
        property: "clock"
        from: 0
        to: 3600000
        duration: 3600000 / Math.max(0.1, root.speed)
    }

    Item {
        y: root.topInset
        width: root.width
        height: Math.max(0, root.height - root.topInset)
        clip: true

        SpriteLayer {
            y: -root.topInset
            width: root.width
            height: root.height
            pose: root.pose
            packDir: root.packDir
            packMeta: root.packMeta
            pixel: root.pixel
        }
    }
}
