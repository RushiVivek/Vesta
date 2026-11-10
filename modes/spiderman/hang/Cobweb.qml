import QtQuick
import QtQuick.Shapes

// A cobweb over a panel's corner, sticking it to the bar: strands out from
// the corner and sagging rings between them, drawn in code so it scales
// cleanly. `t` (0..1) grows it in. Placed with its centre on the corner.
Item {
    id: root

    property string corner: "tl"
    property real t: 1
    // Its radius in px.
    property real size: 70

    width: 0
    height: 0
    visible: t > 0
    opacity: Math.min(1, t * 1.5)
    scale: 0.4 + 0.6 * t

    // Strand angles (degrees, 0 = right, 90 = down) and lengths (× size):
    // spread round the corner, longer into the panel than out of it.
    readonly property var strands: {
        const out = corner === "tl" ? 1 : -1;
        return [[-90, 0.7], [-45 + (out < 0 ? 90 : 0), 0.55], [0, 1], [35, 0.9], [70, 1], [100, 0.85], [145, 0.6], [180, 0.75]]
            .map(s => [out > 0 ? s[0] : 180 - s[0], s[1]]);
    }

    function point(a, r) {
        const rad = a * Math.PI / 180;
        return { x: Math.cos(rad) * r, y: Math.sin(rad) * r };
    }

    readonly property string path: {
        let d = "";
        const ss = strands.slice().sort((a, b) => a[0] - b[0]);
        for (const s of ss) {
            const p = point(s[0], s[1] * size);
            d += "M 0 0 L " + p.x + " " + p.y + " ";
        }
        // Rings: from strand to strand, sagging toward the centre.
        for (const k of [0.3, 0.55, 0.8]) {
            for (let i = 0; i + 1 < ss.length; i++) {
                const a = point(ss[i][0], Math.min(ss[i][1], 1) * size * k);
                const b = point(ss[i + 1][0], Math.min(ss[i + 1][1], 1) * size * k);
                const mid = point((ss[i][0] + ss[i + 1][0]) / 2, size * k * 0.7);
                d += "M " + a.x + " " + a.y + " Q " + mid.x + " " + mid.y + " " + b.x + " " + b.y + " ";
            }
        }
        return d;
    }

    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "#f2f2f2"
            strokeWidth: Math.max(1.5, root.size / 40)
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: root.path }
        }
    }
}
