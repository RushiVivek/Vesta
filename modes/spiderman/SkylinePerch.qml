import QtQuick
import QtQuick.Shapes
import qs.core
import "../../core/lib/sprites.js" as Sp
import "lib/skyline.js" as K

// Spidey on the skyline: standing on the street in front of the selected
// building, and when it changes, jumping up, firing a web at a building's
// roof corner and swinging along the street to the next one, then landing
// (K.anchorFor, K.leap). A new target mid-swing sets off from where he is
// in the air, with a new web and no jump. Without the
// sprite folder, nothing is drawn.
Item {
    id: root

    // Where he stands (his feet, on the street), in this item's
    // coordinates; null = nowhere.
    property var target: null
    // Swing to a new target; otherwise jump there.
    property bool animate: true
    // (x0, x1) => { x, y }: where a web from x0 to x1 is fired at.
    property var anchorAt: (x0, x1) => ({ x: (x0 + x1) / 2, y: 0 })

    readonly property real speed: Math.max(0.5, Math.min(2, Settings.motionSpeed))
    readonly property var meta: Figures.meta
    readonly property string dir: Figures.dir
    readonly property bool hasFigure: dir !== "" && !!meta
    readonly property real pixel: Sp.scaleFor(meta?.frames?.[meta?.roles?.stand]?.h ?? 48, 0.75 * Math.max(1, Math.min(2, Number(Settings.switchSize) || 1)), height || 1080)
    readonly property real standH: (meta?.frames?.[meta?.roles?.stand]?.h ?? 48) * pixel

    // The swing, in hand points: from, to, round the anchor.
    property point from
    property point to
    property point anchor
    property real t: 1
    property bool placed: false
    // Whether this hop started from the street (so it starts with a jump).
    property bool jumped: true
    readonly property var at: K.leap(from, to, anchor, standH * 1.1, jumped, t)
    readonly property bool swinging: hop.running

    function url(name: string): string {
        return name && dir !== "" ? "file://" + dir + "/" + name + ".png" : "";
    }

    onTargetChanged: {
        if (!target)
            return;
        // His hand: a body's height over his feet.
        const goal = Qt.point(target.x, target.y - standH);
        const here = Qt.point(at.x, at.y);
        if (!placed || !animate || (Math.abs(here.x - goal.x) < 1 && Math.abs(here.y - goal.y) < 1)) {
            hop.stop();
            from = goal;
            to = goal;
            anchor = Qt.point(goal.x, goal.y - 1);
            t = 1;
            placed = true;
            return;
        }
        const a = anchorAt(here.x, goal.x);
        jumped = !swinging;
        from = here;
        to = goal;
        anchor = Qt.point(a.x, a.y);
        hop.restart();
    }

    NumberAnimation {
        id: hop
        target: root
        property: "t"
        from: 0
        to: 1
        duration: 380 / root.speed
    }

    // The web, from his hand up to the roof corner.
    Shape {
        visible: root.hasFigure && root.swinging && root.at.phase === "swing"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: "#f2f2f2"
            strokeWidth: 2
            startX: root.at.x
            startY: root.at.y
            PathLine {
                x: root.anchor.x
                y: root.anchor.y
            }
        }
    }

    SpriteFigure {
        readonly property var roles: root.meta?.roles ?? {}
        readonly property string phase: root.swinging ? root.at.phase : "stand"
        // At rest he stands upright (the pack's `rest` pose; `stand` is a
        // fighting crouch in some sets).
        // Through the landing: 0 -> 1 over the hop's last 15 % of the swing.
        readonly property real landing: Math.max(0, Math.min(1, (root.t - 0.895) / 0.105))
        readonly property string role: (phase === "jump" ? (roles.shoot ?? roles.flip?.[0] ?? roles.stand) : phase === "swing" ? (root.meta?.rotate ? (roles.swing?.[0] ?? roles.stand) : Sp.frameAt(roles.swing, root.t) || roles.stand) : phase === "land" ? (Sp.frameAt(roles.land, landing) || roles.stand) : (roles.rest ?? roles.stand)) || ""
        visible: root.hasFigure && root.placed && root.target !== null
        // Jumping and landing on his feet (a body's height under his hand);
        // swinging from his hand, turned with the web as the desktop swing
        // turns him (lib/swing.js); standing on the street.
        pose: phase === "swing" ? { x: root.at.x, y: root.at.y, by: "hand", angle: root.meta?.rotate ? -root.at.angle * 0.8 : 0, alpha: 1 } : phase === "stand" ? { x: root.to.x, y: root.to.y + root.standH, by: "feet", angle: 0, alpha: 1 } : { x: root.at.x, y: root.at.y + root.standH, by: "feet", angle: 0, alpha: 1 }
        source: root.url(role)
        metric: root.meta?.frames?.[role] ?? null
        pixel: root.pixel
        face: root.to.x < root.from.x ? -1 : 1
    }
}
