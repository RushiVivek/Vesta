import QtQuick

// Your own arm, rising from the bottom of the screen in the thwip pose.
// Placed with its origin on the shooter's nozzle and turned toward the hook
// by Swing. Placeholder art ("we will change the hand later"): to replace it,
// redraw art/swing/*.svg (run art/swing/frames.py) and set `nozzle` and
// `wristY` below to where the new drawing's shooter and wrist are.
Item {
    id: root

    // 1 = shooting right (right arm), -1 = left (the left arm, a mirror).
    property int dir: 1
    // 0..1: how far the hand has tipped into the screen at the wrist.
    property real flick: 0
    // Pixels the arm is drawn back along its length (the line pulling).
    property real pull: 0

    // The drawing is 120 x 200 units, pointing up.
    readonly property size art: Qt.size(120, 200)
    // Where the web leaves the shooter, in drawing units.
    readonly property point nozzle: Qt.point(60, 121.6)
    // The wrist line the hand tips about, in drawing units.
    readonly property real wristY: 128
    // Drawing units -> pixels.
    readonly property real k: 2.5

    Item {
        id: limb
        x: -root.nozzle.x * root.k
        y: -root.nozzle.y * root.k + root.pull
        width: root.art.width * root.k
        height: root.art.height * root.k
        transform: Scale {
            origin.x: root.nozzle.x * root.k
            xScale: root.dir < 0 ? -1 : 1
        }

        // The hand sits under the forearm so the cuff covers the join.
        Image {
            anchors.fill: parent
            source: "art/swing/hand.png"
            smooth: true
            mipmap: true
            // Tips into the screen: a turn about the wrist's own axis, in
            // perspective.
            transform: Rotation {
                origin.y: root.wristY * root.k
                axis { x: 1; y: 0; z: 0 }
                angle: 45 * root.flick
            }
        }
        Image {
            anchors.fill: parent
            source: "art/swing/arm.png"
            smooth: true
            mipmap: true
        }
    }
}
