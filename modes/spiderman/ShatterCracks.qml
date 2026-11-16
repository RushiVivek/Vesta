import QtQuick
import QtQuick.Shapes
import "../../services/lib/shatter.js" as S

// Cracks in a shard of the broken-screen power menu (Shatter), drawn as
// broken edges rather than lines: a soft shadow beside a dark ragged
// split that narrows to a point, with a thin glint of light along it.
Shape {
    id: root

    // Lines of {x, y}, each from where the crack starts to where it runs out.
    property var lines: []
    // Across, where a crack starts (px).
    property real crackWidth: 5
    // How dark the split, its shadow and its glint are; all multiplied by
    // `strength` (the glass fading as it mends).
    property real body: 0.62
    property real shade: 0.32
    property real glint: 0.55
    property real strength: 1
    // Varies the raggedness, and how far the shadow falls (screen scale).
    property int seed: 0
    property real s: 1

    function outlines(width, dx, dy) {
        return lines.map((l, n) => S.ribbon(l, width, seed + n).map(p => Qt.point(p.x + dx, p.y + dy)));
    }

    readonly property var splits: outlines(crackWidth, 0, 0)
    readonly property var shadows: outlines(crackWidth * 1.7, 1.8 * s, 2.6 * s)
    readonly property var glints: lines.map(l => l.map(p => Qt.point(p.x - 0.8, p.y - 0.8)))

    visible: lines.length > 0
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: "transparent"
        fillColor: Qt.rgba(0, 0, 0, root.shade * root.strength)
        fillRule: ShapePath.WindingFill
        PathMultiline { paths: root.shadows }
    }
    ShapePath {
        strokeColor: Qt.rgba(0, 0, 0, 0.4 * root.body * root.strength)
        strokeWidth: 0.6
        fillColor: Qt.rgba(0.03, 0.04, 0.07, root.body * root.strength)
        fillRule: ShapePath.WindingFill
        joinStyle: ShapePath.RoundJoin
        PathMultiline { paths: root.splits }
    }
    ShapePath {
        strokeColor: Qt.rgba(1, 1, 1, root.glint * root.strength)
        strokeWidth: 1.1
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap
        PathMultiline { paths: root.glints }
    }
}
