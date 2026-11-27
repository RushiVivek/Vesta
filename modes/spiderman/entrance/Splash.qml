import QtQuick
import qs.core

// The app grid opens as a comic splash page: a red-and-yellow halftone
// burst grows from the centre, THWIP! pops, and the grid slams in a little
// too big and tilted, overshoots and settles flat. Closing: the grid
// shrinks and tilts away while the dim fades; no burst, no sound.
WebEntrance {
    id: root

    enter: enterAnim
    leave: leaveAnim

    readonly property Item stack: moved?.parent ?? null
    readonly property real cx: moved ? moved.x + moved.width / 2 : 0
    readonly property real cy: moved ? moved.y + moved.height / 2 : 0
    readonly property real span: target ? Math.min(target.width, target.height) : 0

    onResetting: {
        burst.opacity = 0;
        word.opacity = 0;
    }

    // Under the grid: an inked yellow starburst filled with red halftone
    // dots, bigger at the centre.
    Canvas {
        id: burst
        parent: root.stack
        z: (root.moved?.z ?? 0) - 0.5
        width: root.span * 0.95
        height: width
        x: root.cx - width / 2
        y: root.cy - height / 2
        visible: opacity > 0
        opacity: 0
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d");
            const r = width / 2;
            g.reset();
            if (r <= 0)
                return;
            g.beginPath();
            const points = 18;
            for (let i = 0; i < points * 2; i++) {
                const a = Math.PI * i / points - Math.PI / 2;
                const d = (i % 2 === 0 ? 0.98 : 0.68) * r;
                const px = r + Math.cos(a) * d, py = r + Math.sin(a) * d;
                if (i === 0)
                    g.moveTo(px, py);
                else
                    g.lineTo(px, py);
            }
            g.closePath();
            g.fillStyle = "#ffd23f";
            g.fill();
            g.save();
            g.clip();
            g.fillStyle = "#c8102e";
            const step = Math.max(8, r / 22);
            for (let y = step / 2; y < width; y += step) {
                for (let x = step / 2 + ((Math.round(y / step) % 2) ? step / 2 : 0); x < width; x += step) {
                    const d = Math.hypot(x - r, y - r) / r;
                    const dot = step * 0.48 * (1 - d * 0.9);
                    if (dot <= 0.5)
                        continue;
                    g.beginPath();
                    g.arc(x, y, dot, 0, Math.PI * 2);
                    g.fill();
                }
            }
            g.restore();
            g.lineWidth = Math.max(3, r / 80);
            g.strokeStyle = "#0b0b0f";
            g.stroke();
        }
    }

    ThwipWord {
        id: word
        parent: root.stack
        z: (root.moved?.z ?? 0) + 1
        x: root.cx
        y: root.cy - root.span * 0.18
        size: Math.max(48, root.span * 0.11)
    }

    ParallelAnimation {
        id: enterAnim
        PropertyAction { target: root.target; property: "visible"; value: true }
        PropertyAction { target: root.moved; property: "opacity"; value: 0 }
        NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 200 / root.speed; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PropertyAction { target: burst; property: "opacity"; value: 1 }
            NumberAnimation { target: burst; property: "scale"; from: 0.15; to: 1.05; duration: 220 / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: burst; property: "opacity"; to: 0; duration: 180 / root.speed; easing.type: Easing.InQuad }
        }
        SequentialAnimation {
            PauseAnimation { duration: 60 / root.speed }
            ScriptAction { script: Sounds.play("thwip") }
            PropertyAction { target: word; property: "opacity"; value: 1 }
            NumberAnimation { target: word; property: "scale"; from: 0.6; to: 1.15; duration: 90 / root.speed; easing.type: Easing.OutQuad }
            NumberAnimation { target: word; property: "scale"; to: 1; duration: 60 / root.speed }
            PauseAnimation { duration: 80 / root.speed }
            NumberAnimation { target: word; property: "opacity"; to: 0; duration: 140 / root.speed }
        }
        SequentialAnimation {
            PauseAnimation { duration: 120 / root.speed }
            ParallelAnimation {
                NumberAnimation { target: root.moved; property: "opacity"; to: 1; duration: 80 / root.speed }
                NumberAnimation { target: root.moved; property: "scale"; from: 1.35; to: 0.96; duration: 220 / root.speed; easing.type: Easing.InCubic }
                NumberAnimation { target: root.moved; property: "rotation"; from: -6; to: 1; duration: 220 / root.speed; easing.type: Easing.InCubic }
            }
            ParallelAnimation {
                NumberAnimation { target: root.moved; property: "scale"; to: 1; duration: 160 / root.speed; easing.type: Easing.OutBack }
                NumberAnimation { target: root.moved; property: "rotation"; to: 0; duration: 160 / root.speed; easing.type: Easing.OutBack }
            }
        }
    }

    SequentialAnimation {
        id: leaveAnim
        ScriptAction { script: root.resetting() }
        ParallelAnimation {
            NumberAnimation { target: root.moved; property: "scale"; to: 0.85; duration: 300 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.moved; property: "rotation"; to: -6; duration: 300 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.moved; property: "opacity"; to: 0; duration: 300 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: 380 / root.speed; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
        ScriptAction { script: root.reset() }
    }
}
