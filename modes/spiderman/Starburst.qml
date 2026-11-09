import QtQuick
import QtQuick.Shapes
import qs.core

// A number badge (an app's key on the home screen): a yellow comic
// starburst, inked, with ink lettering.
Frame {
    id: root

    readonly property int points: 12
    readonly property real line: 1.5

    foreground: Theme.ink
    // Room for the points around the number.
    padding: 5

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            objectName: "star"
            fillColor: Theme.highlight
            strokeColor: Theme.ink
            strokeWidth: root.line
            joinStyle: ShapePath.MiterJoin

            PathPolyline {
                // Alternate outer and inner points around the centre, the
                // outline inset by half its width to stay inside.
                path: {
                    const cx = root.width / 2, cy = root.height / 2;
                    const outer = Math.min(cx, cy) - root.line / 2;
                    const inner = outer * 0.68;
                    const pts = [];
                    for (let i = 0; i <= 2 * root.points; i++) {
                        const r = i % 2 === 0 ? outer : inner;
                        const a = Math.PI * i / root.points - Math.PI / 2;
                        pts.push(Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a)));
                    }
                    return pts;
                }
            }
        }
    }
}
