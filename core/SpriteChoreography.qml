import QtQuick
import "lib/sprites.js" as Sp

// A choreography made of sprite moves (SpriteMove), for one panel or popup:
// the mode lists the moves that bring it in (`enterSequence`) and take it
// out (`exitSequence`, or another list by why it's leaving: `exitFor`).
// The moves say where the panel is (pose.target) as well as what's drawn
// around it (webs, a figure), so the web and the panel move on one clock in
// one window and can never drift apart.
//
// Once the entrance ends its last pose is held (nothing runs) while the
// panel stays open; it's asked again when the panel's place changes (a
// popup moving up as another leaves). Closing mid-entrance, or reopening
// mid-exit, carries on from where everything is.
//
// What's drawn goes into the window's content item, in screen coordinates:
// the panel's window must cover the screen (see core/lib/place.js).
//
// A move's context `c`, besides SpriteMove's figure fields (scale, roles,
// rotate, tip, tipEnd, metric(n), t0, start):
//   w, h      the screen
//   topInset  where the free screen starts: under a top bar, else 0
//   rest      { x, y, w, h }: the panel's place on screen when at rest
//   body      the same for the part that hangs (Choreography.body), = rest
//             without one
//   side      -1 or 1: the direction from the panel toward the screen centre
//   figure    whether the figure plays this time (rolled at each entrance)
//   reason, urgent: as Choreography
//   shot, burst: the figure's projectile and burst frames ([] without)
// And a pose may carry target: { dx, dy (offset from rest), angle
// (radians), px, py (what it turns about, in the panel's px), alpha }.
Choreography {
    id: root

    property list<Component> enterSequence
    property list<Component> exitSequence
    // The figure may play (a mode turns it off for things that repeat).
    property bool allowFigure: true
    // Where what's drawn sits in the window's stack: over everything, or
    // (negative) under the panels (a popup's webs behind the popups).
    property real layerZ: 1000
    // The figure (and his comic word) may sit elsewhere in the stack than
    // his webs: over the popups while their webs stay under.
    property real figureZ: layerZ
    readonly property Item drawing: spriteLayer
    readonly property Item figureDrawing: figureZ === layerZ ? spriteLayer : figureOverlay

    // The moves, made once: they keep no state between runs.
    readonly property var enterMoves: enterSequence.map(c => c.createObject(root))
    readonly property var exitMoves: exitSequence.map(c => c.createObject(root))

    // The moves that take it out, by why it's leaving (see Choreography.reason).
    function exitFor(reason: string): var {
        return exitMoves;
    }

    // The web tile when no figure is built (the mode's own art).
    property url fallbackStrip
    // The figure (Figures) and how often it shows up.
    property string packDir: Figures.dir
    property var packMeta: Figures.meta
    property real chance: {
        const c = Number(Settings.figureChance);
        return isNaN(c) ? 1 : Math.max(0, Math.min(1, c));
    }
    readonly property real size: Math.max(1, Math.min(2, Number(Settings.switchSize) || 1))
    // Where the free screen starts: under the bar when it's at the top.
    // (Read with care: unit tests have no Registry.)
    property real topInset: {
        try {
            return Registry.components.includes("bar") && Settings.barPosition !== "bottom" ? Theme.barHeight : 0;
        } catch (e) {
            return 0;
        }
    }
    // The screen: the window this is drawn in covers it.
    property size screenSize: Qt.size(Window.width, Window.height)
    readonly property real pixel: Sp.scaleFor(packMeta?.frames?.[packMeta?.roles?.stand]?.h ?? 48, size, screenSize.height || 1080)

    // The current pose (see SpriteMove), null when nothing is drawn.
    property var pose: null
    // The figure's reach into the target (Choreography.cover), wherever the
    // pose has moved the target to.
    cover: {
        const p = pose, m = p?.role ? packMeta?.frames?.[p.role] : null;
        if (!m || !target)
            return { left: 0, right: 0 };
        const r = rectOf(target.parent);
        r.x += p.target?.dx ?? 0;
        r.y += p.target?.dy ?? 0;
        return Sp.edgeCover(r, Sp.figureSpan(p, m, pixel));
    }
    // Something is drawn (entering, held or leaving).
    property bool busy: false
    readonly property bool running: tick.running
    property real clock: 0
    property bool figure: false
    // The moves playing and where they are (Sp.advance), or null.
    property var run: null
    // After the entrance: the last move and its end, asked again to hold.
    property var held: null

    function rectOf(item: Item): var {
        if (!item)
            return { x: 0, y: 0, w: 0, h: 0 };
        const p = item.mapToItem(null, 0, 0);
        return { x: p.x, y: p.y, w: item.width, h: item.height };
    }

    function ctx(mt0: real, start: var): var {
        // Where it sits at rest: its surface (the target's parent) doesn't move.
        const rest = rectOf(target?.parent ?? null);
        let body = rest;
        if (body && root.body && target) {
            const p = root.body.mapToItem(target, 0, 0);
            body = { x: rest.x + p.x, y: rest.y + p.y, w: root.body.width, h: root.body.height };
        }
        const w = screenSize.width, h = screenSize.height;
        const meta = packMeta;
        return {
            w: w, h: h, topInset: topInset, rest: rest, body: body,
            side: rest.x + rest.w / 2 > w / 2 ? -1 : 1,
            figure: figure, reason: reason, urgent: urgent,
            t0: mt0, start: start, scale: pixel,
            roles: meta?.roles ?? null, rotate: meta?.rotate ?? false,
            tip: meta?.tip ?? null, tipEnd: meta?.tipEnd ?? [],
            shot: meta?.shot ?? [], burst: meta?.burst ?? [],
            metric: n => meta?.frames?.[n] ?? { w: 24, h: 48, hx: 12, hy: 0 }
        };
    }

    function rollFigure(): bool {
        return allowFigure && packMeta !== null && packMeta !== undefined && (urgent || Math.random() < chance);
    }

    // Plays `moves` from now, starting from whatever is drawn.
    function play(moves: var) {
        held = null;
        if (!moves || moves.length === 0) {
            finish(shown);
            return;
        }
        // A fresh run starts the clock again; one already running (closed
        // mid-entrance) carries on, so the poses join up.
        if (!tick.running) {
            run = null;
            clock = 0;
            tick.restart();
        }
        const t0 = clock;
        const start = pose;
        run = { moves: moves, i: 0, mt0: t0, start: start, end: moves[0].end(ctx(t0, start)) };
        busy = true;
        step();
    }

    // The moves ran out: held open, or gone.
    function finish(open: bool) {
        run = null;
        tick.stop();
        if (!open) {
            pose = null;
            busy = false;
            place(null);
            target.visible = false;
        }
    }

    function step() {
        const r = run;
        if (!r)
            return;
        const res = Sp.advance(r.moves, r, clock, (mt0, start) => ctx(mt0, start));
        if (res.done) {
            if (shown) {
                // Held: the last move, asked again at its end.
                const last = r.moves[r.moves.length - 1];
                held = { move: last, mt0: r.mt0, start: r.start, end: r.end };
                pose = last.pose(ctx(r.mt0, r.start), r.end);
                place(pose);
            }
            finish(shown);
            return;
        }
        pose = res.pose;
        place(pose);
    }

    // The held pose again, where the panel is now.
    function refresh() {
        if (!held || run)
            return;
        pose = held.move.pose(ctx(held.mt0, held.start), held.end);
        place(pose);
    }

    // Moves the panel as the pose says.
    function place(p: var) {
        if (!target)
            return;
        const tg = p?.target ?? null;
        target.x = tg?.dx ?? 0;
        target.y = tg?.dy ?? 0;
        target.opacity = tg?.alpha ?? 1;
        turn.origin.x = tg?.px ?? 0;
        turn.origin.y = tg?.py ?? 0;
        turn.angle = (tg?.angle ?? 0) * 180 / Math.PI;
    }

    onShownChanged: {
        if (!target)
            return;
        if (shown) {
            figure = rollFigure();
            target.visible = true;
            play(enterMoves);
        } else {
            play(exitFor(reason));
        }
    }

    // A freshly loaded choreography (startup, or after a mode switch) takes
    // over without replaying an entrance: open, it's held where the
    // entrance ends.
    onTargetChanged: {
        if (!target)
            return;
        target.transform = [turn];
        watch();
        run = null;
        tick.stop();
        pose = null;
        place(null);
        target.visible = shown;
        busy = shown;
        if (shown && enterMoves.length > 0) {
            figure = false;
            // Stepped past the end, the state is left on the last move.
            const st = { i: 0, mt0: 0, start: null, end: enterMoves[0].end(ctx(0, null)) };
            Sp.advance(enterMoves, st, Infinity, (mt0, start) => ctx(mt0, start));
            held = { move: enterMoves[enterMoves.length - 1], mt0: st.mt0, start: st.start, end: st.end };
            refresh();
        }
    }

    Rotation {
        id: turn
    }

    onClockChanged: step()

    // Drives the clock, at Motion speed.
    NumberAnimation {
        id: tick
        target: root
        property: "clock"
        from: 0
        to: 3600000
        duration: 3600000 / root.speed
    }

    // Where its place can change: the surface and everything it sits in (a
    // list moving its rows, or moving as a whole when anchored to the
    // bottom). Watched while the pose is held.
    property var watched: []

    function watch() {
        unwatch();
        const items = [];
        for (let it = target?.parent ?? null; it; it = it.parent)
            items.push(it);
        for (const it of items) {
            it.xChanged.connect(refresh);
            it.yChanged.connect(refresh);
            it.widthChanged.connect(refresh);
            it.heightChanged.connect(refresh);
        }
        watched = items;
    }

    function unwatch() {
        for (const it of watched) {
            it.xChanged.disconnect(refresh);
            it.yChanged.disconnect(refresh);
            it.widthChanged.disconnect(refresh);
            it.heightChanged.disconnect(refresh);
        }
        watched = [];
    }

    Component.onDestruction: unwatch()

    // Drawn over everything in the window, in screen coordinates.
    SpriteLayer {
        id: spriteLayer
        parent: root.Window.window ? root.Window.window.contentItem : root
        z: root.layerZ
        pose: root.pose
        packDir: root.packDir
        // The figure's web and splats even when he isn't playing (the
        // moves leave his frame out then).
        packMeta: root.packMeta
        pixel: root.pixel
        face: root.pose?.face ?? 1
        fallbackStrip: root.fallbackStrip
        figureParent: root.figureDrawing
    }

    // Where the figure goes when figureZ differs: at the same origin as
    // spriteLayer, so his coordinates mean the same thing.
    Item {
        id: figureOverlay
        parent: spriteLayer.parent
        z: root.figureZ
    }
}
