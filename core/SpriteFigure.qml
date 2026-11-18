import QtQuick

// One frame of a sprite figure, placed by a pose (see SpriteMove): pixel
// art kept sharp, mirrored when facing left, turned about its anchor point.
Item {
    id: root

    property var pose: null
    // Frame image and its { w, h, hx, hy, tx } in sprite px.
    property url source
    property var metric: null
    property real pixel: 1
    // 1 = drawn as is (facing right), -1 = mirrored.
    property int face: 1

    visible: pose !== null && metric !== null && String(source) !== ""
    x: pose?.x ?? 0
    y: pose?.y ?? 0
    opacity: pose?.alpha ?? 1
    rotation: (pose?.angle ?? 0) * 180 / Math.PI

    Item {
        transform: Scale { xScale: root.face }

        Image {
            readonly property string by: root.pose?.by ?? "hand"
            readonly property real w: root.metric?.w ?? 0
            x: -(by === "feet" ? w / 2
                 : by === "top" ? (root.metric?.tx ?? w / 2)
                 : (root.metric?.hx ?? 0)) * root.pixel
            y: -(by === "feet" ? (root.metric?.h ?? 0)
                 : by === "top" ? 0
                 : (root.metric?.hy ?? 0)) * root.pixel
            width: (root.metric?.w ?? 0) * root.pixel
            height: (root.metric?.h ?? 0) * root.pixel
            source: root.source
            smooth: false
            mipmap: false
        }
    }
}
