import QtQuick
import "lib/sprites.js" as Sp

// A switch animation made of sprite moves (SpriteMove), for any mode: the
// mode lists the moves for a switch it leads (`leadSequence`) and for a quick
// press or a switch it didn't start (`chainSequence`); this plays them, keeps the seam and
// the workspaces' slide in step with Hyprland, and dispatches the switch at
// the end of the move marked `fires`.
//
// The figure's frames come from SwitchStage (a SpriteSource reading the
// mode's built figures): `packDir` and `packMeta` (its frames.json). Without
// them the moves still run, drawing only the strip (`fallbackStrip`).
SwitchOverlay {
    id: root

    property list<Component> leadSequence
    property list<Component> chainSequence
    property url fallbackStrip

    property string packDir: ""
    property var packMeta: null
    // A window going along with the switch (a move-and-follow bind): a
    // function giving its rect { x, y, w, h, old } in this monitor's px
    // (`old`: still on the workspace being left), or null. Moves may tie a
    // second line to it (pose.tether).
    property var carryRect: null

    // The moves, made once: they keep no state between switches.
    readonly property var leadMoves: leadSequence.map(c => c.createObject(root))
    readonly property var chainMoves: chainSequence.map(c => c.createObject(root))

    // The current pose (see SpriteMove), null when nothing is drawn.
    property var pose: null

    // The Size setting, kept to its choices' range (a hand edit could say anything).
    readonly property real size: Math.max(1, Math.min(2, Number(Settings.switchSize) || 1))
    readonly property real pixel: Sp.scaleFor(packMeta?.frames?.[packMeta?.roles?.stand]?.h ?? 48, size, height)
    readonly property real ground: height - Math.round(26 * height / 540)

    // ms since the animation started, at Motion speed.
    property real clock: 0
    property var seg: null

    function url(name: string): string {
        return name !== "" && packDir !== "" ? "file://" + packDir + "/" + name + ".png" : "";
    }

    function metric(name: string): var {
        return packMeta?.frames?.[name] ?? { w: 24, h: 48, hx: 12, hy: 0 };
    }

    // Where the workspaces are at segment time t: from cam0 toward target,
    // on Hyprland's curve once the slide starts.
    function camAt(s: var, t: real): real {
        if (t < s.tSlide)
            return s.cam0;
        return s.cam0 + (s.target - s.cam0) * Sp.bezier(curve, (t - s.tSlide) / ms);
    }

    function ctx(s: var, t0: real, start: var): var {
        const w = width;
        return {
            w: w, h: height, dir: s.dir, quick: s.quick,
            ground: ground, anchorY: height * 0.1,
            tSlide: s.tSlide, slide: ms, t0: t0, start: start,
            scale: pixel,
            roles: packMeta?.roles ?? null, rotate: packMeta?.rotate ?? false,
            tip: packMeta?.tip ?? null, tipEnd: packMeta?.tipEnd ?? [],
            seam: t => Sp.seamX(s.dir, s.target, root.camAt(s, t), w),
            carry: root.carryRect,
            metric: n => root.metric(n)
        };
    }

    // A new segment. `chained`: carry on from where he is (a quick press).
    function begin(d: int, quick: bool, chained: bool) {
        // A switch still winding up is sent first, never dropped.
        if (seg && !seg.firedDone) {
            seg.firedDone = true;
            fired();
        }
        const fresh = !busy;
        const t0 = fresh ? 0 : clock;
        const s = {
            dir: d, quick: quick, firedDone: quick, t0: t0,
            cam0: chained && seg ? camAt(seg, clock - seg.t0) : 0,
            target: chained && seg ? seg.target + d : d,
            moves: quick ? chainMoves : leadMoves,
            i: 0, mt0: 0, start: chained ? pose : null, tSlide: 0
        };
        if (!quick) {
            // The slide starts when the windup (up to the `fires` move) ends.
            let t = 0;
            for (const m of s.moves) {
                t = m.end(ctx(s, t, null));
                if (m.fires)
                    break;
            }
            s.tSlide = t;
        }
        if (s.moves.length === 0)
            return;
        s.end = s.moves[0].end(ctx(s, 0, s.start));
        dir = d;
        seg = s;
        if (fresh) {
            clock = 0;
            busy = true;
            tick.restart();
        }
        step();
    }

    function lead(d: int) {
        begin(d, false, false);
    }

    function follow(d: int) {
        begin(d, true, busy);
    }

    function step() {
        const s = seg;
        if (!s)
            return;
        const t = clock - s.t0;
        while (t >= s.end) {
            const m = s.moves[s.i];
            const endPose = m.pose(ctx(s, s.mt0, s.start), s.end) ?? s.start;
            if (m.fires && !s.firedDone) {
                s.firedDone = true;
                fired();
            }
            if (seg !== s)
                return;
            s.i++;
            if (s.i >= s.moves.length) {
                seg = null;
                pose = null;
                busy = false;
                tick.stop();
                return;
            }
            s.start = endPose;
            s.mt0 = s.end;
            s.end = s.moves[s.i].end(ctx(s, s.mt0, s.start));
        }
        pose = s.moves[s.i].pose(ctx(s, s.mt0, s.start), t);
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

    SpriteStrip {
        visible: root.pose?.strip != null && (root.pose?.strip?.alpha ?? 0) > 0
        opacity: root.pose?.strip?.alpha ?? 0
        from: root.pose?.strip ? Qt.point(root.pose.strip.from.x, root.pose.strip.from.y) : Qt.point(0, 0)
        to: root.pose?.strip ? Qt.point(root.pose.strip.to.x, root.pose.strip.to.y) : Qt.point(0, 0)
        source: root.packMeta ? root.url(root.packMeta.web) : root.fallbackStrip
        pixel: root.pixel
    }

    SpriteStrip {
        visible: root.pose?.tether != null && (root.pose?.tether?.alpha ?? 0) > 0
        opacity: root.pose?.tether?.alpha ?? 0
        from: root.pose?.tether ? Qt.point(root.pose.tether.from.x, root.pose.tether.from.y) : Qt.point(0, 0)
        to: root.pose?.tether ? Qt.point(root.pose.tether.to.x, root.pose.tether.to.y) : Qt.point(0, 0)
        source: root.packMeta ? root.url(root.packMeta.web) : root.fallbackStrip
        pixel: root.pixel
    }

    Image {
        readonly property var splat: root.pose?.splat ?? null
        visible: splat !== null && root.packMeta !== null
        source: splat ? root.url(splat.name) : ""
        width: sourceSize.width * root.pixel
        height: sourceSize.height * root.pixel
        x: (splat?.x ?? 0) - width / 2
        y: (splat?.y ?? 0) - height / 2
        smooth: false
    }

    SpriteFigure {
        pose: root.pose
        source: root.url(root.pose?.role ?? "")
        metric: root.pose ? root.metric(root.pose.role) : null
        pixel: root.pixel
        face: root.dir < 0 ? -1 : 1
    }

    // A comic sound-effect word (THWIP!), popping in and fading.
    Item {
        readonly property var word: root.pose?.word ?? null
        readonly property real t: word?.t ?? 1
        visible: word !== null && t > 0 && t < 1
        x: word?.x ?? 0
        y: word?.y ?? 0
        opacity: 1 - Math.max(0, t - 0.6) / 0.4
        scale: t < 0.3 ? 0.6 + t / 0.3 * 0.55 : 1.15 - Math.min(1, (t - 0.3) / 0.2) * 0.15
        rotation: -8 * root.dir

        Text {
            x: -implicitWidth / 2 + 3
            y: -implicitHeight / 2 + 3
            text: parent.word?.text ?? ""
            font.family: Theme.titleFont
            font.pixelSize: Math.round(40 * (Theme.titleScale || 1))
            color: Theme.ink
        }
        Text {
            x: -implicitWidth / 2
            y: -implicitHeight / 2
            text: parent.word?.text ?? ""
            font.family: Theme.titleFont
            font.pixelSize: Math.round(40 * (Theme.titleScale || 1))
            color: "#f2f2f2"
            style: Text.Outline
            styleColor: Theme.ink
        }
    }
}
