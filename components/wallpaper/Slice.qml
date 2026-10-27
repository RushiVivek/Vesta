import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.core
import qs.services
import "../../services/lib/carousel.js" as C

// One wallpaper in the Slices style: a tall slanted strip. The row of slices
// is centred; the middle one is wide and shows its whole picture, the others
// are narrow strips showing the middle part of theirs, and can be clicked.
// The slant is a Shape mask on a layer, which stays crisp at any size.
Item {
    id: root

    property var item: null
    property int itemIndex: 0
    property int current: 0
    // The middle card's box; the wide slice is as wide as the card.
    property real cardW: 600
    property real cardH: 340
    signal picked(int index)

    readonly property int d: itemIndex - current
    readonly property int reach: C.reach("slices")
    readonly property int count: 2 * reach + 1
    readonly property real total: 2 * cardW
    readonly property real slant: C.slant(total, count)
    readonly property bool middle: d === 0
    // Slices past the last one shown wait just outside the row, unseen.
    readonly property bool shown: Math.abs(d) <= reach
    readonly property var cell: C.slices(count, total, reach)[Math.max(0, Math.min(count - 1, d + reach))]

    width: cell.width + slant
    height: cardH
    x: (parent ? parent.width : 0) / 2 - total / 2 + cell.x - slant / 2 + (shown ? 0 : (d < 0 ? -1 : 1) * 70 * total / 840)
    y: (parent ? parent.height : 0) / 2 - height / 2
    z: 10 - Math.abs(d)
    opacity: shown ? (middle ? 1 : 0.85) : 0
    visible: opacity > 0.01

    readonly property int moveMs: Settings.reduceMotion ? 0 : 340 / Settings.motionSpeed
    Behavior on x {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }
    Behavior on width {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }

    Picture {
        id: picture
        path: root.item ? root.item.path : ""
    }

    Item {
        id: content
        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 1)
        }

        // The whole picture inside the slant when open; the middle part
        // of it, filling the strip, when narrow.
        Image {
            x: root.middle ? root.slant : 0
            width: root.middle ? parent.width - 2 * root.slant : parent.width
            height: parent.height
            source: picture.url
            sourceSize.width: 512
            fillMode: root.middle ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: root.middle ? 0 : 0.25
            Behavior on opacity {
                NumberAnimation {
                    duration: root.moveMs
                }
            }
        }
    }

    // White where the slice is: a slanted parallelogram.
    Item {
        id: mask
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        visible: false

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "white"
                strokeColor: "transparent"
                startX: root.slant
                startY: 0
                PathLine {
                    x: root.width
                    y: 0
                }
                PathLine {
                    x: root.width - root.slant
                    y: root.height
                }
                PathLine {
                    x: 0
                    y: root.height
                }
                PathLine {
                    x: root.slant
                    y: 0
                }
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: content
        maskEnabled: true
        maskSource: mask
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.shown
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(root.itemIndex)
    }
}
