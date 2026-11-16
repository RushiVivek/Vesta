import QtQuick
import QtQuick.Effects

// Spider-Man coming through the screen (Shatter's entrance), hanging on a
// web that runs up off the top of the screen. Before the break (`since` <
// 0) he is a dark blurred shadow behind the glass, swinging closer; after
// it he comes out feet first in full colour, straight at the viewer, and
// fades.
Item {
    id: root

    // ms since the break (negative before it), and how long before it the
    // shadow appears.
    property real since: -700
    property real approachMs: 700
    property real burstMs: 340
    // Sizes are for a 1080 px tall screen.
    readonly property real s: height / 1080

    readonly property real u: Math.max(0, Math.min(1, 1 + since / approachMs))
    readonly property real v: Math.max(0, Math.min(1, since / burstMs))
    // Of the picture's natural size: small and far before the break, then
    // past the viewer.
    readonly property real k: s * (since <= 0 ? 0.012 + 0.26 * u * u * u : 0.27 + 1.3 * v * v)
    readonly property real cx: width / 2
    readonly property real cy: height / 2 - (70 * (1 - u) + 60 * v) * s
    // His hands on the web: right of the middle, at the top of the picture,
    // a little way down so the web ends inside his grip.
    readonly property real hx: cx + 0.15 * pic.width * k
    readonly property real hy: cy - 0.46 * pic.height * k

    visible: u > 0 && since < burstMs
    opacity: since > 0 ? 1 - Math.max(0, v - 0.75) / 0.25 : 0.6
    layer.enabled: since <= 0
    layer.effect: MultiEffect {
        colorization: 1
        colorizationColor: "#000000"
        blurEnabled: true
        blur: 0.45
    }

    // The web, behind him so it disappears into his hands.
    Rectangle {
        readonly property real sx: root.cx + 40 * root.s
        readonly property real sy: -20
        x: sx
        y: sy - height / 2
        width: Math.hypot(root.hx - sx, root.hy - sy)
        height: Math.max(1.5, 2 + 9 * root.k)
        radius: height / 2
        color: "#f2f2f2"
        antialiasing: true
        transformOrigin: Item.Left
        rotation: Math.atan2(root.hy - sy, root.hx - sx) * 180 / Math.PI
    }
    Image {
        id: pic
        source: Qt.resolvedUrl("art/leap.png")
        smooth: true
        mipmap: true
        x: root.cx - width / 2
        y: root.cy - height / 2
        scale: root.k
    }
}
