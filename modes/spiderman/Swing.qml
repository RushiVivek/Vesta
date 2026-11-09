import QtQuick
import qs.core

// The web swing between workspaces (the approved spike, spikes/swing).
//
// lead: your arm rises from the bottom of the screen, the web fires and its
// cone of strands sticks to the seam (the edge of this workspace on the side
// you're going), the line goes taut, and then the switch is dispatched
// (fired, ~300 ms in). Hyprland slides on the same curve we draw with, so
// the hooked point reels down the line with the seam. At halfway the hand
// lets go: web and cone vanish, and the workspace carries on.
// follow: Hyprland is already moving (scroll, swipe, the overview), so the
// web shows already stuck and pulling.
SwitchOverlay {
    id: root

    // Phases, 0 -> 1.
    property real show: 0   // arm in / out
    property real shot: 0   // web flying to the seam
    property real stick: 0  // cone spreading on the seam
    property real taut: 0   // windup: line straight, wrist drawn back
    property real slide: 0  // Hyprland's slide (same curve)
    property real loose: 0  // let go: the line whips back
    property real fade: 0   // the cone going
    property real flick: 0  // the wrist tipping in as it fires
    property real thwip: 0  // the sound-effect word

    // A lead whose fired() hasn't gone yet.
    property bool armed: false

    // The hand, low in the middle of the screen; the arm runs off the bottom.
    readonly property point hand: Qt.point(width / 2 - dir * 140, height - 120)
    // The hook sits a bit above the middle of the seam.
    readonly property real hookY: height * 0.38
    // The seam: the screen edge before the slide, the opposite edge after.
    readonly property real edgeX: dir > 0 ? width * (1 - slide) : width * slide
    readonly property real edge0: dir > 0 ? width : 0
    // Reeling in: the hooked point slides down the seam as it comes over,
    // so it stays on the original line. Once let go it rides off with it.
    property real letGoY: -1
    readonly property real hookNowY: letGoY >= 0 ? letGoY
        : hand.y + (hookY - hand.y) * (edgeX - hand.x) / (edge0 - hand.x)
    readonly property real aim: Math.atan2(hookY - hand.y, edge0 - hand.x)
    // How far the arm has drawn back: the windup, then the reel.
    readonly property real pull: 30 * taut + 70 * Math.min(1, slide / 0.5) * (1 - loose)
    // Where the web leaves the wrist.
    readonly property point nozzle: Qt.point(hand.x - Math.cos(aim) * pull, hand.y - Math.sin(aim) * pull)

    readonly property var spline: [curve[0], curve[1], curve[2], curve[3], 1, 1]
    function ms_(n) { return Math.round(n / speed); }

    function reset(d) {
        // A lead still winding up is sent before this one starts.
        if (armed) {
            armed = false;
            fired();
        }
        for (const a of [seq, followSeq, release, coneOut, handOut, flickAnim, thwipAnim])
            a.stop();
        dir = d;
        letGoY = -1;
        show = 0; shot = 0; stick = 0; taut = 0; slide = 0; loose = 0; fade = 0; flick = 0; thwip = 0;
        busy = true;
    }

    function lead(d) {
        reset(d);
        armed = true;
        seq.restart();
    }

    function follow(d) {
        reset(d);
        // Too late to shoot: already stuck and pulling.
        shot = 1; stick = 1; taut = 1;
        followSeq.restart();
    }

    function done() {
        busy = false;
    }

    // Halfway over, the hand lets go.
    onSlideChanged: if (slide >= 0.5 && letGoY < 0 && busy) {
        letGoY = hookNowY;
        release.restart();
        coneOut.restart();
        handOut.restart();
    }

    NumberAnimation { id: release; target: root; property: "loose"; to: 1; duration: root.ms_(160); easing.type: Easing.OutQuad }
    NumberAnimation { id: coneOut; target: root; property: "fade"; to: 1; duration: root.ms_(160); easing.type: Easing.OutQuad }
    NumberAnimation { id: handOut; target: root; property: "show"; to: 0; duration: root.ms_(260); easing.type: Easing.InQuad }

    SequentialAnimation {
        id: flickAnim
        NumberAnimation { target: root; property: "flick"; to: 1; duration: root.ms_(50); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "flick"; to: 0; duration: root.ms_(220); easing.type: Easing.OutBack }
    }

    NumberAnimation { id: thwipAnim; target: root; property: "thwip"; from: 0; to: 1; duration: root.ms_(260) }

    SequentialAnimation {
        id: seq
        NumberAnimation { target: root; property: "show"; to: 1; duration: root.ms_(70); easing.type: Easing.OutBack }
        // The flick and the word run on their own, so they don't hold it up.
        ScriptAction { script: { flickAnim.restart(); thwipAnim.restart(); } }
        NumberAnimation { target: root; property: "shot"; to: 1; duration: root.ms_(90); easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "stick"; to: 1; duration: root.ms_(60); easing.type: Easing.OutBack }
        NumberAnimation { target: root; property: "taut"; to: 1; duration: root.ms_(80); easing.type: Easing.InQuad }
        ScriptAction {
            script: {
                root.armed = false;
                root.fired();
            }
        }
        NumberAnimation { target: root; property: "slide"; to: 1; duration: root.ms_(root.ms); easing.type: Easing.BezierSpline; easing.bezierCurve: root.spline }
        NumberAnimation { target: root; property: "show"; to: 0; duration: root.ms_(120) }
        ScriptAction { script: root.done() }
    }

    SequentialAnimation {
        id: followSeq
        ParallelAnimation {
            NumberAnimation { target: root; property: "show"; to: 1; duration: root.ms_(40) }
            NumberAnimation { target: root; property: "slide"; to: 1; duration: root.ms_(root.ms - 15); easing.type: Easing.BezierSpline; easing.bezierCurve: root.spline }
        }
        NumberAnimation { target: root; property: "show"; to: 0; duration: root.ms_(120) }
        ScriptAction { script: root.done() }
    }

    // Under the web: it runs out over the palm, nearer to you.
    SwingArm {
        x: root.hand.x
        y: root.hand.y
        dir: root.dir
        flick: root.flick
        pull: root.pull
        opacity: root.show
        // Rises in from below the screen edge.
        transform: Translate { y: 160 * (1 - root.show) }
        // Drawn pointing up, so it turns a quarter more than the aim.
        rotation: root.aim * 180 / Math.PI + 90
    }

    SwingWeb {
        anchors.fill: parent
        swing: root
    }

    // THWIP! beside the wrist, as the web fires (leads only).
    Item {
        visible: root.thwip > 0 && root.thwip < 1
        x: root.hand.x - root.dir * 170
        y: root.hand.y - 300
        opacity: 1 - Math.max(0, root.thwip - 0.6) / 0.4
        scale: root.thwip < 0.3 ? 0.6 + root.thwip / 0.3 * 0.55 : 1.15 - Math.min(1, (root.thwip - 0.3) / 0.2) * 0.15
        rotation: -8 * root.dir

        Text {
            x: 3
            y: 3
            text: "THWIP!"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(44)
            color: Theme.ink
        }
        Text {
            text: "THWIP!"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(44)
            color: "#f2f2f2"
            style: Text.Outline
            styleColor: Theme.ink
        }
    }
}
