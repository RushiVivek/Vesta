import QtQuick
import QtQuick.Shapes
import qs.core
import "../../services/lib/shatter.js" as S
import "../../services/lib/power.js" as P

// Spider-Man's power menu (ModeDef.powerView): the screen itself, broken.
// A still of the monitor is cut into six shards round a hole, one per
// action, clockwise from the top like the ring. Only draws and reports the
// pointer; PowerScreen decides what a press means. The geometry is in
// services/lib/shatter.js.
//
// Opening, in ms at Motion speed 1: 0-700 Spider-Man's shadow swings closer
// behind the glass; 700 he breaks through the middle (flash, shake, shards
// thrown out and tilted, fragments); 700-1040 he flies out past the viewer;
// the names fade in and the mouse works from 1250. An action that runs
// bursts its shard into small pieces; closing without one pulls the glass back together.
Item {
    id: root

    // The power view's interface (see components/power/PowerScreen.qml).
    property int selected: -1
    property bool holding: false
    property real progress: 0
    property bool shown: false
    property int ran: -1
    property var holdBy: ""
    signal hovered(int index)
    signal pressed(int index)
    signal released
    readonly property bool fullScreen: true

    // A new crack pattern each time the menu opens.
    property int seed: 1
    readonly property var layout: width > 0 && height > 0 ? S.layout(width, height, seed) : null
    // The still is in (or given up on, `plain`): there is something to draw.
    property bool ready: false
    // No still arrived: the shards are plain dark glass.
    property bool plain: false
    // ms of the opening since the still came in (at Motion speed 1), and
    // since the break.
    property real t: -1
    readonly property real since: t - breakAt
    readonly property real breakAt: 700
    readonly property real settleAt: 1250
    // The shards are at rest and the mouse may choose.
    readonly property bool settled: ready && shown && t >= settleAt
    // After closing: 0-1 through the glass pulling back together, and
    // through the action's shard falling out.
    property real mend: 0
    property real fall: 0
    property bool closing: false
    // Where the hold cracks start: the pointer on its shard (mouse), or
    // null for the hole's rim (key). Kept after letting go, for a shard
    // that bursts with its cracks.
    property var crackFrom: null
    // The shard being cracked, and how far: follows the hold, and pulls
    // back when it is let go early.
    property int crackShard: -1
    property real crackProgress: 0
    readonly property real speed: Math.max(0.5, Math.min(2, Number(Settings.motionSpeed) || 1))
    readonly property real s: Math.min(width, height) / 1080
    // Where on its shard a mouse hold started (the shard's own coordinates).
    property point holdFrom

    readonly property real restPush: 20

    // How far shard i rests from its place, so the main cracks between
    // shards vary: some wide, some narrow.
    function restOf(i) {
        return layout ? restPush * (0.5 + 1.1 * S.rnd(layout, i + 1900)) : restPush;
    }
    readonly property real chosenPush: 15

    function pts(line) {
        return line.map(p => Qt.point(p.x, p.y));
    }

    // The closing, in ms at Motion speed 1: the shards pull together
    // (0-200), the hole's pieces fly back in one by one (from 180, 45 ms
    // apart, 170 ms each), and the whole picture settles over it at the end.
    readonly property real mendMs: 780

    // What is under the pointer: { index, x, y } with the point in the
    // shard's own coordinates. index -1 is the hole, -2 a gap between shards.
    function hit(x, y) {
        const L = layout;
        if (!L)
            return { index: -2, x: x, y: y };
        for (let i = 0; i < 6; i++) {
            const push = restOf(i) + (i === selected ? chosenPush : 0), a = S.mid(L, i);
            const lx = x - push * Math.cos(a), ly = y - push * Math.sin(a);
            if (S.inside(S.shard(L, i), lx, ly))
                return { index: i, x: lx, y: ly };
        }
        const dx = x - L.cx, dy = y - L.cy;
        return { index: Math.hypot(dx, dy) < S.rimRadius(L, Math.atan2(dy, dx)) + restPush ? -1 : -2, x: x, y: y };
    }

    // Opening: wait until the pointer is hidden, take the still, then draw.
    function begin() {
        opening.stop();
        mending.stop();
        falling.stop();
        ready = false;
        plain = false;
        closing = false;
        t = -1;
        mend = 0;
        fall = 0;
        crackFrom = null;
        retract.stop();
        crackShard = -1;
        crackProgress = 0;
        seed = 1 + Math.floor(Math.random() * 100000);
        still.item?.clear();
        snap.interval = area.containsMouse ? 30 : 90;
        snap.restart();
        giveUp.restart();
    }

    function start() {
        snap.stop();
        giveUp.stop();
        ready = true;
        if (Settings.reduceMotion) {
            t = opening.to;
        } else {
            t = 0;
            opening.restart();
        }
    }

    // Closing: the chosen shard bursts, or the glass mends. Before the
    // glass has broken (or with Reduce motion) the screen is whole at once.
    function finish() {
        snap.stop();
        giveUp.stop();
        opening.stop();
        closing = true;
        if (Settings.reduceMotion || since <= 0)
            mend = 1;
        else if (ran >= 0)
            falling.restart();
        else
            mending.restart();
    }

    onShownChanged: {
        if (shown)
            begin();
        else
            finish();
    }
    // `holding` and `holdBy` change together, in either order.
    function holdStarted() {
        if (holding && holdBy !== "") {
            retract.stop();
            crackShard = selected;
            crackFrom = holdBy === "mouse" ? { x: holdFrom.x, y: holdFrom.y } : null;
        }
    }
    onHoldingChanged: holdStarted()
    onHoldByChanged: holdStarted()
    onProgressChanged: {
        if (progress > 0 && holding) {
            retract.stop();
            crackProgress = progress;
        } else if (progress === 0 && crackProgress > 0 && !retract.running) {
            retract.from = crackProgress;
            retract.start();
        }
    }
    NumberAnimation {
        id: retract
        target: root
        property: "crackProgress"
        to: 0
        duration: 200 / root.speed
        easing.type: Easing.InQuad
    }

    NumberAnimation {
        id: opening
        target: root
        property: "t"
        from: 0
        to: 1800
        duration: to / root.speed
    }
    NumberAnimation {
        id: mending
        target: root
        property: "mend"
        from: 0
        to: 1
        duration: root.mendMs / root.speed
    }
    NumberAnimation {
        id: falling
        target: root
        property: "fall"
        from: 0
        to: 1
        duration: 650 / root.speed
    }
    Component.onCompleted: {
        if (shown)
            begin();
    }

    // The still (ShatterStill), loaded by path: see there. The compositor
    // draws the pointer into a capture, so the pointer is hidden over this
    // window (see `area`) until the still is taken.
    Loader {
        id: still
        anchors.fill: parent
        source: Qt.resolvedUrl("ShatterStill.qml")
    }
    Connections {
        target: still.item

        function onHasContentChanged() {
            if (still.item.hasContent && root.shown && !root.ready)
                root.start();
        }
    }
    Timer {
        id: snap
        onTriggered: still.item?.capture()
    }
    // No still (no capture protocol, or it failed): carry on without it.
    Timer {
        id: giveUp
        interval: 400
        onTriggered: {
            if (!root.ready) {
                root.plain = true;
                root.start();
            }
        }
    }

    // Behind the glass.
    Rectangle {
        anchors.fill: parent
        visible: root.ready
        color: "#050508"
    }
    // The pieces of the hole, flying back in as the glass mends.
    Item {
        anchors.fill: parent
        z: 1.5
        visible: root.ready && root.mend > 0

        Repeater {
            model: root.layout ? S.holePieces(root.layout) : []

            Shape {
                id: bitBack

                required property var modelData
                required property int index
                readonly property int count: S.holePieces(root.layout).length
                // A shuffled order, so they come back one here, one there.
                readonly property int order: Math.floor(S.rnd(root.layout, index + 1700) * 1000) * 100 + index
                readonly property real start: 180 + 45 * rankOf(order)
                readonly property real e: Math.max(0, Math.min(1, (root.mend * root.mendMs - start) / 170))
                readonly property real land: 1 - Math.pow(1 - e, 3)
                readonly property real away: (1 - land) * (200 + 160 * S.rnd(root.layout, index + 1800)) * root.s

                function rankOf(o) {
                    let rank = 0;
                    for (let k = 0; k < count; k++)
                        if (Math.floor(S.rnd(root.layout, k + 1700) * 1000) * 100 + k < o)
                            rank++;
                    return rank;
                }

                anchors.fill: parent
                visible: e > 0
                opacity: Math.min(1, e * 4)
                preferredRendererType: Shape.CurveRenderer
                transform: [
                    Scale {
                        origin.x: bitBack.modelData.c.x
                        origin.y: bitBack.modelData.c.y
                        xScale: 1 + 0.9 * (1 - bitBack.land)
                        yScale: xScale
                    },
                    Rotation {
                        origin.x: bitBack.modelData.c.x
                        origin.y: bitBack.modelData.c.y
                        angle: 70 * (1 - bitBack.land) * (bitBack.index % 2 ? 1 : -1)
                    },
                    Translate {
                        x: bitBack.away * Math.cos(bitBack.modelData.a)
                        y: bitBack.away * Math.sin(bitBack.modelData.a)
                    }
                ]

                ShapePath {
                    strokeColor: Qt.rgba(1, 1, 1, 0.7 * (1 - bitBack.land))
                    strokeWidth: 1
                    joinStyle: ShapePath.RoundJoin
                    fillColor: "#16264d"
                    fillItem: root.plain ? null : (still.item?.texture ?? null)
                    PathPolyline { path: root.pts(bitBack.modelData.poly) }
                }
            }
        }
    }

    // The whole still: before the break, and over the glass as it mends.
    Shape {
        id: whole
        anchors.fill: parent
        z: 2
        visible: root.ready && (root.since <= 0 || root.mend > 0)
        opacity: root.since <= 0 ? 1 : Math.max(0, Math.min(1, (root.mend * root.mendMs - 730) / 50))
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: "#16264d"
            fillItem: root.plain ? null : (still.item?.texture ?? null)
            PathPolyline { path: [Qt.point(0, 0), Qt.point(root.width, 0), Qt.point(root.width, root.height), Qt.point(0, root.height), Qt.point(0, 0)] }
        }
    }

    Item {
        id: glass

        // The pull back together, 0-1 (the first 200 ms of the closing).
        readonly property real pull: Math.min(1, root.mend * root.mendMs / 200)
        // Cracks, sheen and names fade as it pulls together.
        readonly property real keep: 1 - pull
        // How the shards move after the break: thrown out (kick), then at
        // rest (out).
        readonly property real out: root.since <= 0 ? 0 : 1 - Math.exp(-root.since / 120)
        readonly property real kick: root.since <= 0 ? 0 : Math.exp(-root.since / 190)

        width: parent.width
        height: parent.height
        z: 1
        visible: root.ready && root.layout !== null && root.since > 0
        // Drawn at twice the resolution and scaled down, so the thin bright
        // edges and glints on slanted cracks don't show stair-steps.
        layer.enabled: visible
        layer.textureSize: Qt.size(width * 2, height * 2)
        layer.smooth: true
        layer.mipmap: true
        // The whole screen shakes on the hit.
        x: root.since > 0 ? 16 * root.s * Math.exp(-root.since / 130) * Math.sin(root.since / 14) : 0
        y: root.since > 0 ? 11 * root.s * Math.exp(-root.since / 130) * Math.cos(root.since / 11) : 0

        Repeater {
            model: root.layout ? P.ACTIONS : []

            Item {
                id: piece

                required property var modelData
                required property int index
                readonly property bool chosen: index === root.selected
                readonly property real mid: S.mid(root.layout, index)
                readonly property var poly: root.pts(S.shard(root.layout, index))
                readonly property var fineLines: S.fineCracks(root.layout, index)
                // Some cracks bold, most medium, some faint: 2, 1, 0.
                readonly property var fineKind: fineLines.map((l, n) => {
                    const r = S.rnd(root.layout, index * 40 + n + 2000);
                    return r < 0.28 ? 2 : r > 0.7 ? 0 : 1;
                })
                function fineOf(kind) {
                    return fineLines.filter((l, n) => fineKind[n] === kind);
                }
                readonly property var labelAt: S.labelAt(root.layout, index, label.width / 2 + 4, label.height / 2 + 2)
                // The selected shard comes a little further out.
                property real lift: chosen ? root.chosenPush : 0
                readonly property real push: ((root.restOf(index) * glass.out + 75 * root.s * glass.kick) + lift) * (1 - glass.pull)
                readonly property real tilt: (-9 * glass.kick * (0.6 + 0.8 * S.rnd(root.layout, index + 11)) + 1.6 * glass.out * (index % 2 ? 1 : -1)) * (1 - glass.pull)
                // This shard's action ran: it bursts into small pieces.
                readonly property bool bursts: index === root.ran && root.fall > 0
                // The hold's cracks, grown as far as the hold has got.
                readonly property real crackAt: index === root.ran ? 1 : index === root.crackShard ? root.crackProgress : 0
                // Worked out once per hold, not on every frame of it.
                readonly property bool cracking: crackAt > 0
                readonly property var holdPaths: cracking ? S.holdPaths(root.layout, index, root.crackFrom) : []
                readonly property var crackLines: crackAt > 0 ? S.grow(holdPaths, crackAt) : []


                Behavior on lift {
                    NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                }

                width: glass.width
                height: glass.height
                transform: [
                    Translate { x: piece.push * Math.cos(piece.mid); y: piece.push * Math.sin(piece.mid) },
                    // Almost flat: a tilt that stays makes the picture look
                    // zoomed in.
                    Rotation {
                        origin.x: root.width / 2
                        origin.y: root.height / 2
                        axis { x: -Math.sin(piece.mid); y: Math.cos(piece.mid); z: 0 }
                        angle: piece.tilt
                    }
                ]

                // The shard whole: its picture, cracks and name.
                Item {
                    anchors.fill: parent
                    visible: !piece.bursts

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        // The picture (or plain glass), with a dark edge.
                        ShapePath {
                            strokeColor: Qt.rgba(0, 0, 0, 0.55 * glass.keep)
                            strokeWidth: 3
                            joinStyle: ShapePath.RoundJoin
                            fillColor: "#16264d"
                            fillItem: root.plain ? null : (still.item?.sharp ?? null)
                            PathPolyline { path: piece.poly }
                        }
                        // Darkened a little, so the names read on a white page.
                        ShapePath {
                            strokeColor: "transparent"
                            fillColor: Qt.rgba(0, 0, 0, root.plain ? 0 : 0.2 * glass.keep)
                            PathPolyline { path: piece.poly }
                        }
                        // The sheen across the glass, and its bright edge:
                        // yellow on the selected shard.
                        ShapePath {
                            strokeColor: Qt.rgba(piece.chosen ? Theme.highlight.r : 1, piece.chosen ? Theme.highlight.g : 1, piece.chosen ? Theme.highlight.b : 1, (piece.chosen ? 1 : 0.75) * glass.keep)
                            strokeWidth: piece.chosen ? 4 : 1
                            joinStyle: ShapePath.RoundJoin
                            fillGradient: LinearGradient {
                                x1: 0
                                y1: 0
                                x2: root.width * (0.6 + 0.4 * S.rnd(root.layout, piece.index + 3))
                                y2: root.height
                                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.26 * glass.keep) }
                                GradientStop { position: 0.34; color: Qt.rgba(1, 1, 1, 0.03 * glass.keep) }
                                GradientStop { position: 0.40; color: Qt.rgba(1, 1, 1, 0.1 * glass.keep) }
                                GradientStop { position: 0.43; color: Qt.rgba(1, 1, 1, 0.14 * glass.keep) }
                                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.2 * glass.keep) }
                                GradientStop { position: 0.72; color: Qt.rgba(0, 0, 0, 0.22 * glass.keep) }
                                GradientStop { position: 1; color: Qt.rgba(0.6, 0.77, 1, 0.2 * glass.keep) }
                            }
                            PathPolyline { path: piece.poly }
                        }
                    }
                    // The smaller cracks, and the hold's, as broken edges. Each
                    // is cut off inside the shard, so none crosses a gap.
                    ShatterCracks {
                        anchors.fill: parent
                        lines: piece.fineOf(0)
                        crackWidth: Math.max(2, 2.8 * root.s)
                        body: 0.4
                        shade: 0.16
                        glint: 0.35
                        strength: glass.keep
                        seed: piece.index * 50
                        s: root.s
                    }
                    ShatterCracks {
                        anchors.fill: parent
                        lines: piece.fineOf(1)
                        crackWidth: Math.max(3, 5.5 * root.s)
                        strength: glass.keep
                        seed: piece.index * 50 + 10
                        s: root.s
                    }
                    ShatterCracks {
                        anchors.fill: parent
                        lines: piece.fineOf(2)
                        crackWidth: Math.max(4.5, 9 * root.s)
                        body: 0.78
                        shade: 0.42
                        glint: 0.75
                        strength: glass.keep
                        seed: piece.index * 50 + 20
                        s: root.s
                    }
                    ShatterCracks {
                        anchors.fill: parent
                        lines: piece.crackLines
                        crackWidth: Math.max(3.5, 6.5 * root.s)
                        body: 0.72
                        shade: 0.4
                        glint: 0.75
                        strength: glass.keep
                        seed: piece.index * 50 + 30
                        s: root.s
                    }
                    // Where the pointer is pressing the glass.
                    Rectangle {
                        visible: piece.crackAt > 0 && root.crackFrom !== null
                        x: (root.crackFrom?.x ?? 0) - width / 2
                        y: (root.crackFrom?.y ?? 0) - height / 2
                        width: 9
                        height: 9
                        radius: 4.5
                        color: "white"
                        border.color: Qt.rgba(0, 0, 0, 0.5)
                        border.width: 1
                    }

                    // The action's name and the letter to hold.
                    Column {
                        id: label
                        opacity: Math.max(0, Math.min(1, (root.t - 1000) / 250)) * glass.keep
                        x: piece.labelAt.x - width / 2
                        y: piece.labelAt.y - height / 2
                        spacing: -2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: piece.modelData.name
                            color: piece.chosen ? Theme.highlight : "#ffffff"
                            style: Text.Outline
                            styleColor: Theme.ink
                            font.family: Theme.titleFont
                            font.weight: Theme.titleWeight
                            // Smaller on a small monitor, so the name fits its shard.
                            font.pixelSize: Math.max(22, Math.round(34 * root.s))
                            font.letterSpacing: 1
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: piece.modelData.key.toUpperCase()
                            color: piece.chosen ? Theme.highlight : "#ffffff"
                            style: Text.Outline
                            styleColor: Theme.ink
                            font.family: Theme.titleFont
                            font.weight: Theme.titleWeight
                            font.pixelSize: Math.max(14, Math.round(20 * root.s))
                        }
                    }
                }

                // Bursting: small pieces flying out from where it was held,
                // toward the viewer, then falling away.
                Repeater {
                    model: piece.bursts ? S.shardPieces(root.layout, piece.index, root.crackFrom) : []

                    Shape {
                        id: chip

                        required property var modelData
                        required property int index
                        readonly property real r: S.rnd(root.layout, piece.index * 300 + index * 7 + 3000)
                        // Those nearest the press go first.
                        readonly property real delay: Math.min(0.22, modelData.d / (1600 * root.s))
                        readonly property real e: Math.max(0, Math.min(1, (root.fall - delay) / (1 - delay)))
                        readonly property real fly: (1 - Math.pow(1 - e, 2)) * (50 + 280 * r) * root.s
                        readonly property real dir: modelData.a + (S.rnd(root.layout, piece.index * 300 + index * 7 + 3001) - 0.5) * 0.8

                        anchors.fill: parent
                        opacity: 1 - Math.max(0, e - 0.55) / 0.45
                        preferredRendererType: Shape.CurveRenderer
                        transform: [
                            Scale {
                                origin.x: chip.modelData.c.x
                                origin.y: chip.modelData.c.y
                                xScale: 1 + (0.3 + 0.9 * chip.r) * chip.e
                                yScale: xScale
                            },
                            Rotation {
                                origin.x: chip.modelData.c.x
                                origin.y: chip.modelData.c.y
                                angle: (chip.r - 0.5) * 420 * chip.e
                            },
                            Translate {
                                x: chip.fly * Math.cos(chip.dir)
                                y: chip.fly * Math.sin(chip.dir) + 520 * root.s * chip.e * chip.e
                            }
                        ]

                        ShapePath {
                            strokeColor: Qt.rgba(1, 1, 1, 0.55)
                            strokeWidth: 1
                            joinStyle: ShapePath.RoundJoin
                            fillColor: "#16264d"
                            fillItem: root.plain ? null : (still.item?.sharp ?? null)
                            PathPolyline { path: root.pts(chip.modelData.poly) }
                        }
                    }
                }
            }
        }
    }

    // Glass fragments flying out of the hole and at the viewer.
    Item {
        id: bits
        anchors.fill: parent
        z: 1
        x: glass.x
        y: glass.y
        visible: root.ready && root.since > 0 && root.since < 1100 && !root.closing

        Repeater {
            model: root.layout ? 26 : 0

            Shape {
                id: bit

                required property int index
                readonly property real r: S.rnd(root.layout, index + 200)
                readonly property real a: index * 2.4 + r * 0.8
                readonly property real v: Math.max(0, Math.min(1, root.since / (520 + 500 * S.rnd(root.layout, index + 250))))
                readonly property real size: (10 + 34 * S.rnd(root.layout, index + 220)) * root.s
                readonly property real reach: (240 + 900 * S.rnd(root.layout, index + 230)) * root.s
                readonly property real dist: root.layout.holeR * 0.6 + reach * (1 - Math.pow(1 - v, 2))

                visible: v > 0 && v < 1
                x: root.width / 2 + dist * Math.cos(a)
                y: root.height / 2 + dist * Math.sin(a) + 260 * root.s * v * v
                scale: 1 + (1 + 5 * S.rnd(root.layout, index + 260)) * v
                rotation: 500 * v * (S.rnd(root.layout, index + 270) - 0.5)
                opacity: 1 - Math.max(0, v - 0.7) / 0.3
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: Qt.rgba(1, 1, 1, 0.9)
                    strokeWidth: 0.8
                    fillColor: Qt.rgba(0.8, 0.9, 1, 0.38)
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: [Qt.point(0, -bit.size * 0.6), Qt.point(bit.size * (0.3 + 0.5 * S.rnd(root.layout, bit.index + 280)), bit.size * 0.3), Qt.point(-bit.size * (0.2 + 0.4 * S.rnd(root.layout, bit.index + 290)), bit.size * 0.5), Qt.point(0, -bit.size * 0.6)]
                    }
                }
            }
        }
    }

    ShatterFigure {
        anchors.fill: parent
        z: 3
        since: root.since
        approachMs: root.breakAt
        visible: root.ready && !root.closing && root.t >= 0 && root.since < burstMs
    }

    // The flash of the hit.
    Rectangle {
        anchors.fill: parent
        z: 3
        color: "white"
        opacity: root.since > 0 && root.since < 110 && !root.closing ? 0.8 * (1 - root.since / 110) : 0
    }

    // What to do next (the ring says this in its middle).
    ModeFrame {
        id: hint
        role: "caption"
        z: 4
        visible: root.ready && !root.closing
        opacity: Math.max(0, Math.min(1, (root.t - 1000) / 250))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        width: hintText.implicitWidth + 4 * padding + inset + 16
        height: hintText.implicitHeight + 2 * padding + inset
        rotation: tilt
        antialiasing: tilt !== 0
        borderWidth: 0
        color: Qt.rgba(0, 0, 0, 0.6)
        textColor: "white"

        Text {
            id: hintText
            x: (hint.width - hint.inset - implicitWidth) / 2
            y: hint.padding
            text: root.holding ? "Keep holding" : root.selected >= 0 ? "Hold " + P.ACTIONS[root.selected].key.toUpperCase() + " or Enter" : "Hold a letter"
            color: hint.foreground
            font.family: Theme.titleFont
            font.weight: Theme.titleWeight
            font.pixelSize: 22
            font.letterSpacing: 1
        }
    }

    MouseArea {
        id: area

        z: 5
        // The shard the press went down on, -1 for none.
        property int pressedOn: -1
        property int over: -2

        anchors.fill: parent
        hoverEnabled: true
        // No pointer until the still is taken, or it would be in it.
        cursorShape: !root.ready ? Qt.BlankCursor : over >= 0 && root.settled ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPositionChanged: mouse => {
            if (!root.settled)
                return;
            const h = root.hit(mouse.x, mouse.y);
            if (pressedOn >= 0) {
                // Sliding off the shard while holding lets go.
                if (h.index !== pressedOn) {
                    pressedOn = -1;
                    over = -2;
                    root.released();
                    return;
                }
            } else if (h.index >= 0 && h.index !== over) {
                root.hovered(h.index);
            }
            over = h.index;
        }
        onPressed: mouse => {
            // Too early: swallowed (he is still coming through).
            if (!root.settled)
                return;
            const h = root.hit(mouse.x, mouse.y);
            // The hole: left to PowerScreen, which closes.
            if (h.index === -1) {
                mouse.accepted = false;
                return;
            }
            if (h.index < 0)
                return;
            root.holdFrom = Qt.point(h.x, h.y);
            pressedOn = h.index;
            root.pressed(h.index);
        }
        onReleased: {
            if (pressedOn >= 0)
                root.released();
            pressedOn = -1;
        }
        onCanceled: {
            if (pressedOn >= 0)
                root.released();
            pressedOn = -1;
        }
    }
}
