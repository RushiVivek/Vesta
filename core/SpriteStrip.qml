import QtQuick

// A texture repeated along a line (a web, a thruster trail): the tile runs
// down its own length, kept sharp at `pixel` screen px per sprite px.
Item {
    id: root

    property point from
    property point to
    property url source
    property real pixel: 1

    readonly property real length: Math.hypot(to.x - from.x, to.y - from.y)

    x: from.x
    y: from.y
    // A zero-size item turns about its own origin, the line's start.
    rotation: Math.atan2(to.y - from.y, to.x - from.x) * 180 / Math.PI - 90

    Image {
        x: -width * root.pixel / 2
        width: sourceSize.width
        height: root.length / root.pixel
        scale: root.pixel
        transformOrigin: Item.TopLeft
        source: root.source
        fillMode: Image.TileVertically
        smooth: false
    }
}
