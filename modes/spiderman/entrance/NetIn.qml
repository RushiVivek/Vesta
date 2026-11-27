import QtQuick
import qs.core

// The wallpaper picker is caught in a web: a net is shot across the screen
// from its centre (THWIP!) and the wallpapers (`body`, the stage) spring in
// with it from small to full size; the net fades soon after they land, so
// the picker then looks as it always does. Closing: the wallpapers shrink
// back toward the centre and fade, no net, no sound.
WebEntrance {
    id: root

    enter: enterAnim
    leave: leaveAnim
    readonly property Item net: netCanvas

    readonly property real cx: moved ? moved.x + moved.width / 2 : 0
    readonly property real cy: moved ? moved.y + moved.height / 2 : 0

    onResetting: {
        netCanvas.opacity = 0;
        word.opacity = 0;
    }

    // Spokes from the centre and sagging rings between them, inked: a white
    // strand on a black outline. Across the whole picker, under the
    // wallpapers and the bars (the body and its siblings): the surface keeps
    // its background below z 0.
    Canvas {
        id: netCanvas
        parent: root.moved?.parent ?? null
        z: (root.moved?.z ?? 0) - 0.5
        width: root.target ? Math.hypot(root.target.width, root.target.height) : 0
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
            const spokes = 14;
            const rings = 9;
            const angle = i => Math.PI * 2 * i / spokes + 0.13;
            g.beginPath();
            for (let i = 0; i < spokes; i++) {
                g.moveTo(r, r);
                g.lineTo(r + Math.cos(angle(i)) * r, r + Math.sin(angle(i)) * r);
            }
            for (let k = 1; k <= rings; k++) {
                const d = r * Math.pow(k / rings, 1.35);
                for (let i = 0; i < spokes; i++) {
                    const a0 = angle(i), a1 = angle(i + 1), am = (a0 + a1) / 2;
                    const sag = d * 0.82;
                    if (i === 0)
                        g.moveTo(r + Math.cos(a0) * d, r + Math.sin(a0) * d);
                    g.quadraticCurveTo(r + Math.cos(am) * sag, r + Math.sin(am) * sag,
                        r + Math.cos(a1) * d, r + Math.sin(a1) * d);
                }
            }
            const w = Math.max(2, r / 400);
            g.lineCap = "round";
            g.lineJoin = "round";
            g.strokeStyle = "#0b0b0f";
            g.lineWidth = w * 2.6;
            g.stroke();
            g.strokeStyle = "#f2f2f2";
            g.lineWidth = w;
            g.stroke();
        }
    }

    ThwipWord {
        id: word
        parent: root.target
        z: 1001
        x: root.cx
        y: root.target ? root.target.height * 0.18 : 0
        size: root.target ? Math.max(48, Math.min(root.target.width, root.target.height) * 0.11) : 48
    }

    ParallelAnimation {
        id: enterAnim
        PropertyAction { target: root.target; property: "visible"; value: true }
        NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 200 / root.speed; easing.type: Easing.OutCubic }
        ScriptAction { script: Sounds.play("thwip") }
        SequentialAnimation {
            PropertyAction { target: netCanvas; property: "opacity"; value: 1 }
            NumberAnimation { target: netCanvas; property: "scale"; from: 0.1; to: 1.05; duration: 200 / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: netCanvas; property: "scale"; to: 1; duration: 100 / root.speed; easing.type: Easing.InOutQuad }
            PauseAnimation { duration: 300 / root.speed }
            NumberAnimation { target: netCanvas; property: "opacity"; to: 0; duration: 200 / root.speed; easing.type: Easing.InQuad }
        }
        SequentialAnimation {
            PropertyAction { target: word; property: "opacity"; value: 1 }
            NumberAnimation { target: word; property: "scale"; from: 0.6; to: 1.15; duration: 90 / root.speed; easing.type: Easing.OutQuad }
            NumberAnimation { target: word; property: "scale"; to: 1; duration: 60 / root.speed }
            PauseAnimation { duration: 120 / root.speed }
            NumberAnimation { target: word; property: "opacity"; to: 0; duration: 140 / root.speed }
        }
        SequentialAnimation {
            ParallelAnimation {
                NumberAnimation { target: root.moved; property: "opacity"; from: 0; to: 1; duration: 100 / root.speed }
                NumberAnimation { target: root.moved; property: "scale"; from: 0.1; to: 1.05; duration: 200 / root.speed; easing.type: Easing.OutCubic }
            }
            NumberAnimation { target: root.moved; property: "scale"; to: 1; duration: 100 / root.speed; easing.type: Easing.InOutQuad }
        }
    }

    SequentialAnimation {
        id: leaveAnim
        ScriptAction { script: root.resetting() }
        ParallelAnimation {
            NumberAnimation { target: root.moved; property: "scale"; to: 0.3; duration: 300 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.moved; property: "opacity"; to: 0; duration: 300 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: 350 / root.speed; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
        ScriptAction { script: root.reset() }
    }
}
