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
    // The shards are at rest and the mouse may choose.
    readonly property bool settled: ready && shown
    // Where on its shard a mouse hold started (the shard's own coordinates).
    property point holdFrom

    readonly property real restPush: 20
    readonly property real chosenPush: 15

    function pts(line) {
        return line.map(p => Qt.point(p.x, p.y));
    }

    // What is under the pointer: { index, x, y } with the point in the
    // shard's own coordinates. index -1 is the hole, -2 a gap between shards.
    function hit(x, y) {
        const L = layout;
        if (!L)
            return { index: -2, x: x, y: y };
        for (let i = 0; i < 6; i++) {
            const push = restPush + (i === selected ? chosenPush : 0), a = S.mid(L, i);
            const lx = x - push * Math.cos(a), ly = y - push * Math.sin(a);
            if (S.inside(S.shard(L, i), lx, ly))
                return { index: i, x: lx, y: ly };
        }
        const dx = x - L.cx, dy = y - L.cy;
        return { index: Math.hypot(dx, dy) < S.rimRadius(L, Math.atan2(dy, dx)) + restPush ? -1 : -2, x: x, y: y };
    }

    // Opening: wait until the pointer is hidden, take the still, then draw.
    function begin() {
        ready = false;
        plain = false;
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
    }

    onShownChanged: {
        if (shown)
            begin();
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

    Item {
        id: glass
        width: parent.width
        height: parent.height
        visible: root.ready && root.layout !== null

        Repeater {
            model: root.layout ? P.ACTIONS : []

            Item {
                id: piece

                required property var modelData
                required property int index
                readonly property bool chosen: index === root.selected
                readonly property real mid: S.mid(root.layout, index)
                readonly property var poly: root.pts(S.shard(root.layout, index))
                readonly property var fine: S.fineCracks(root.layout, index).map(root.pts)
                readonly property var labelAt: S.labelAt(root.layout, index)
                // The selected shard comes a little further out.
                property real lift: chosen ? root.chosenPush : 0
                readonly property real push: root.restPush + lift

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
                        angle: 1.6 * (piece.index % 2 ? 1 : -1)
                    }
                ]

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    // The picture (or plain glass), with a dark edge.
                    ShapePath {
                        strokeColor: Qt.rgba(0, 0, 0, 0.55)
                        strokeWidth: 3
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "#16264d"
                        fillItem: root.plain ? null : (still.item?.texture ?? null)
                        PathPolyline { path: piece.poly }
                    }
                    // Darkened a little, so the names read on a white page.
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: Qt.rgba(0, 0, 0, root.plain ? 0 : 0.2)
                        PathPolyline { path: piece.poly }
                    }
                    // The sheen across the glass, and its bright edge:
                    // yellow on the selected shard.
                    ShapePath {
                        strokeColor: piece.chosen ? Theme.highlight : Qt.rgba(1, 1, 1, 0.75)
                        strokeWidth: piece.chosen ? 4 : 1
                        joinStyle: ShapePath.RoundJoin
                        fillGradient: LinearGradient {
                            x1: 0
                            y1: 0
                            x2: root.width * (0.6 + 0.4 * S.rnd(root.layout, piece.index + 3))
                            y2: root.height
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.26) }
                            GradientStop { position: 0.34; color: Qt.rgba(1, 1, 1, 0.03) }
                            GradientStop { position: 0.40; color: Qt.rgba(1, 1, 1, 0.1) }
                            GradientStop { position: 0.43; color: Qt.rgba(1, 1, 1, 0.14) }
                            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.2) }
                            GradientStop { position: 0.72; color: Qt.rgba(0, 0, 0, 0.22) }
                            GradientStop { position: 1; color: Qt.rgba(0.6, 0.77, 1, 0.2) }
                        }
                        PathPolyline { path: piece.poly }
                    }
                    // The smaller cracks: a thin light line with a shadow.
                    // Each is cut off inside the shard, so none crosses a gap.
                    ShapePath {
                        strokeColor: Qt.rgba(0, 0, 0, 0.35)
                        strokeWidth: 2.2
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        capStyle: ShapePath.RoundCap
                        PathMultiline { paths: piece.fine }
                    }
                    ShapePath {
                        strokeColor: Qt.rgba(1, 1, 1, 0.8)
                        strokeWidth: 0.9
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        PathMultiline { paths: piece.fine }
                    }
                }

                // The action's name and the letter to hold.
                Column {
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
                        font.pixelSize: 34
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
                        font.pixelSize: 20
                    }
                }
            }
        }
    }

    // What to do next (the ring says this in its middle).
    ModeFrame {
        id: hint
        role: "caption"
        visible: root.ready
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
            const h = root.settled ? root.hit(mouse.x, mouse.y) : { index: -1 };
            // The hole, or too early: left to PowerScreen, which closes.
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
