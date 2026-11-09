import QtQuick
import QtQuick.Shapes
import qs.core

// A workspace: a skewed comic block. Yellow with ink lettering for the one
// you're on, blue when it has windows, navy when empty.
Frame {
    id: root

    readonly property real line: 2
    // skewX(-12deg): the top leans right by tan(12°) per pixel of height.
    readonly property real lean: Math.tan(12 * Math.PI / 180) * height
    readonly property color fillColor: active ? Theme.highlight : filled ? Theme.surface : Theme.base

    foreground: active ? Theme.ink : Theme.text

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: path
            readonly property real s: root.line / 2

            fillColor: root.fillColor
            strokeColor: Theme.ink
            strokeWidth: root.line
            joinStyle: ShapePath.MiterJoin
            startX: root.lean + path.s
            startY: path.s

            PathLine { x: root.width - path.s; y: path.s }
            PathLine { x: root.width - root.lean - path.s; y: root.height - path.s }
            PathLine { x: path.s; y: root.height - path.s }
            PathLine { x: root.lean + path.s; y: path.s }
        }
    }
}
