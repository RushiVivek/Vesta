import QtQuick
import QtQuick.Shapes
import qs.core

// A notification as a comic speech bubble: white, inked, with a tail at the
// bottom left. The tail needs room below the content (extraHeight). Dark
// text, since the bubble is white.
Frame {
    id: root

    readonly property real tail: 12
    // Round, like a drawn speech balloon.
    readonly property real corner: Math.min(22, (height - tail) / 2)
    readonly property real line: urgent ? 4 : 3

    extraHeight: tail
    foreground: Theme.ink
    // Its heading in red comic lettering (the Daily Bugle look).
    heading: Theme.accent
    muted: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.72)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: path
            // The outline is centred on the path: inset by half of it so it
            // stays inside the frame.
            readonly property real s: root.line / 2
            readonly property real r: root.corner
            readonly property real w: root.width - s
            readonly property real b: root.height - root.tail - s

            fillColor: Theme.text
            strokeColor: root.urgent ? Theme.urgent : Theme.ink
            strokeWidth: root.line
            joinStyle: ShapePath.RoundJoin
            startX: path.s + path.r
            startY: path.s

            PathLine { x: path.w - path.r; y: path.s }
            PathArc { x: path.w; y: path.s + path.r; radiusX: path.r; radiusY: path.r }
            PathLine { x: path.w; y: path.b - path.r }
            PathArc { x: path.w - path.r; y: path.b; radiusX: path.r; radiusY: path.r }
            // The tail, pointing down and to the left.
            PathLine { x: path.s + 44; y: path.b }
            PathLine { x: path.s + 14; y: root.height - path.s }
            PathLine { x: path.s + 28; y: path.b }
            PathLine { x: path.s + path.r; y: path.b }
            PathArc { x: path.s; y: path.b - path.r; radiusX: path.r; radiusY: path.r }
            PathLine { x: path.s; y: path.s + path.r }
            PathArc { x: path.s + path.r; y: path.s; radiusX: path.r; radiusY: path.r }
        }
    }
}
