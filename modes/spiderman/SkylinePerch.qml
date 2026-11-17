import QtQuick
import QtQuick.Shapes
import qs.core
import "../../core/lib/sprites.js" as Sp
import "lib/skyline.js" as K

// Spidey on the skyline: standing on the selected building's roof, and
// swinging to the next one along a short arc (K.arc) when it changes. A new
// target mid-swing sets off from where he is. Without the sprite folder,
// nothing is drawn.
Item {
    id: root

    // Where he stands (his feet), in this item's coordinates; null = nowhere.
    property var target: null
    // Swing to a new target; otherwise jump there.
    property bool animate: true

    readonly property real speed: Math.max(0.5, Math.min(2, Settings.motionSpeed))
    readonly property var meta: Figures.meta
    readonly property string dir: Figures.dir
    readonly property bool hasFigure: dir !== "" && !!meta
    readonly property real pixel: Sp.scaleFor(meta?.frames?.[meta?.roles?.stand]?.h ?? 48, 0.75 * Math.max(1, Math.min(2, Number(Settings.switchSize) || 1)), height || 1080)
    readonly property real standH: (meta?.frames?.[meta?.roles?.stand]?.h ?? 48) * pixel

    property point from
    property point to
    property real t: 1
    property bool placed: false
    readonly property var at: K.arc(from, to, t)
    readonly property bool swinging: hop.running

    function url(name: string): string {
        return name && dir !== "" ? "file://" + dir + "/" + name + ".png" : "";
    }

    onTargetChanged: {
        if (!target)
            return;
        const here = Qt.point(at.x, at.y);
        if (!placed || !animate || (Math.abs(here.x - target.x) < 1 && Math.abs(here.y - target.y) < 1)) {
            hop.stop();
            from = target;
            to = target;
            t = 1;
            placed = true;
            return;
        }
        from = here;
        to = target;
        hop.restart();
    }

    NumberAnimation {
        id: hop
        target: root
        property: "t"
        from: 0
        to: 1
        duration: 220 / root.speed
        easing.type: Easing.InOutSine
    }

    // The web he swings on, from his hand to a point above the middle.
    Shape {
        visible: root.hasFigure && root.swinging
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: "#f2f2f2"
            strokeWidth: 2
            startX: root.at.x
            startY: root.at.y - root.standH
            PathLine {
                x: (root.from.x + root.to.x) / 2
                y: Math.min(root.from.y, root.to.y) - root.standH - 0.3 * Math.abs(root.to.x - root.from.x)
            }
        }
    }

    SpriteFigure {
        readonly property var roles: root.meta?.roles ?? {}
        readonly property string role: (root.swinging ? (root.meta?.rotate ? (roles.swing?.[0] ?? roles.stand) : Sp.frameAt(roles.swing, root.t) || roles.stand) : (roles.stand ?? "")) || ""
        visible: root.hasFigure && root.placed && root.target !== null
        // Standing on his feet; swinging from his hand, held a body's
        // height above the arc so his feet follow it.
        pose: root.swinging ? { x: root.at.x, y: root.at.y - root.standH, by: "hand", angle: root.meta?.rotate ? root.at.angle : 0, alpha: 1 } : { x: root.at.x, y: root.at.y, by: "feet", angle: 0, alpha: 1 }
        source: root.url(role)
        metric: root.meta?.frames?.[role] ?? null
        pixel: root.pixel
        face: root.to.x < root.from.x ? -1 : 1
    }
}
