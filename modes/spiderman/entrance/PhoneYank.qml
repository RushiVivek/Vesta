import QtQuick
import qs.core

// The phone is yanked out from behind the screen: a web shoots up from
// below your view (bottom centre) to the phone, far away and small, and
// pulls it at you; it tumbles on its way (turning on its upright and screen
// axes), rights itself as it arrives with a small overshoot, and the web
// drops away. THWIP! as the web fires. Closing plays it backwards: pulled
// back into the screen, tumbling, no web, no sound. Docking and undocking
// keep Normal's lift.
WebEntrance {
    id: root

    enter: enterAnim
    leave: leaveAnim
    plainOffset: 40
    plainInMs: 240
    plainOutMs: 180

    readonly property Item stack: moved?.parent ?? null
    // The web: from just below the bottom centre of the screen to the
    // phone's centre, `reach` of the way.
    readonly property point from: target && stack ? stack.mapFromItem(target, target.width / 2, target.height + 12) : Qt.point(0, 0)
    readonly property point to: moved ? Qt.point(moved.x + moved.width / 2, moved.y + moved.height / 2) : Qt.point(0, 0)
    property real reach: 0

    // The tumble, set on the body only while the entrance plays.
    property bool tumbling: false
    Rotation {
        id: turnY
        origin.x: root.moved ? root.moved.width / 2 : 0
        origin.y: root.moved ? root.moved.height / 2 : 0
        axis { x: 0; y: 1; z: 0 }
    }
    Rotation {
        id: turnZ
        origin.x: root.moved ? root.moved.width / 2 : 0
        origin.y: root.moved ? root.moved.height / 2 : 0
        axis { x: 0; y: 0; z: 1 }
    }

    function tumble() {
        if (!tumbling && moved) {
            moved.transform = [turnY, turnZ];
            tumbling = true;
        }
    }

    onResetting: {
        if (tumbling && moved)
            moved.transform = [];
        tumbling = false;
        turnY.angle = 0;
        turnZ.angle = 0;
        web.opacity = 0;
        reach = 0;
        word.opacity = 0;
    }

    // One inked strand: a white line on a black outline.
    Item {
        id: web
        parent: root.stack
        z: (root.moved?.z ?? 0) - 0.5
        visible: opacity > 0
        opacity: 0
        readonly property real dx: root.to.x - root.from.x
        readonly property real dy: root.to.y - root.from.y
        x: root.from.x
        y: root.from.y
        rotation: Math.atan2(dy, dx) * 180 / Math.PI
        transformOrigin: Item.TopLeft

        Rectangle {
            y: -3
            width: Math.hypot(web.dx, web.dy) * root.reach
            height: 6
            radius: 3
            color: Theme.ink
        }
        Rectangle {
            y: -1
            width: Math.hypot(web.dx, web.dy) * root.reach
            height: 2
            radius: 1
            color: "#f2f2f2"
        }
    }

    ThwipWord {
        id: word
        parent: root.stack
        z: (root.moved?.z ?? 0) + 1
        x: root.from.x + (root.to.x - root.from.x) * 0.5 + 90
        y: root.from.y + (root.to.y - root.from.y) * 0.6
        size: root.target ? Math.max(40, Math.min(root.target.width, root.target.height) * 0.08) : 40
    }

    ParallelAnimation {
        id: enterAnim
        ScriptAction { script: root.tumble() }
        PropertyAction { target: root.target; property: "visible"; value: true }
        NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 200 / root.speed; easing.type: Easing.OutCubic }
        ScriptAction { script: Sounds.play("thwip") }
        SequentialAnimation {
            PropertyAction { target: web; property: "opacity"; value: 1 }
            NumberAnimation { target: root; property: "reach"; from: 0; to: 1; duration: 100 / root.speed; easing.type: Easing.OutQuad }
            PauseAnimation { duration: 330 / root.speed }
            NumberAnimation { target: web; property: "opacity"; to: 0; duration: 150 / root.speed; easing.type: Easing.InQuad }
        }
        SequentialAnimation {
            PropertyAction { target: word; property: "opacity"; value: 1 }
            NumberAnimation { target: word; property: "scale"; from: 0.6; to: 1.15; duration: 90 / root.speed; easing.type: Easing.OutQuad }
            NumberAnimation { target: word; property: "scale"; to: 1; duration: 60 / root.speed }
            PauseAnimation { duration: 120 / root.speed }
            NumberAnimation { target: word; property: "opacity"; to: 0; duration: 140 / root.speed }
        }
        SequentialAnimation {
            PropertyAction { target: root.moved; property: "scale"; value: 0.08 }
            PropertyAction { target: turnY; property: "angle"; value: -70 }
            PropertyAction { target: turnZ; property: "angle"; value: -30 }
            PauseAnimation { duration: 100 / root.speed }
            ParallelAnimation {
                NumberAnimation { target: root.moved; property: "scale"; to: 1.05; duration: 330 / root.speed; easing.type: Easing.InOutCubic }
                NumberAnimation { target: turnY; property: "angle"; to: 12; duration: 330 / root.speed; easing.type: Easing.InOutCubic }
                NumberAnimation { target: turnZ; property: "angle"; to: 5; duration: 330 / root.speed; easing.type: Easing.InOutCubic }
            }
            ParallelAnimation {
                NumberAnimation { target: root.moved; property: "scale"; to: 1; duration: 120 / root.speed; easing.type: Easing.OutQuad }
                NumberAnimation { target: turnY; property: "angle"; to: 0; duration: 120 / root.speed; easing.type: Easing.OutQuad }
                NumberAnimation { target: turnZ; property: "angle"; to: 0; duration: 120 / root.speed; easing.type: Easing.OutQuad }
            }
            ScriptAction { script: root.resetting() }
        }
    }

    SequentialAnimation {
        id: leaveAnim
        ScriptAction { script: { web.opacity = 0; word.opacity = 0; root.tumble(); } }
        ParallelAnimation {
            NumberAnimation { target: root.moved; property: "scale"; to: 0.08; duration: 380 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: turnY; property: "angle"; to: -70; duration: 380 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: turnZ; property: "angle"; to: -30; duration: 380 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: 400 / root.speed; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
        ScriptAction { script: root.reset() }
    }
}
