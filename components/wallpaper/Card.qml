import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.core
import qs.services
import "../../services/lib/carousel.js" as C

// One wallpaper in the carousel. The card is a box of the screen's shape;
// the preview is fitted inside it, never cropped, and the rounded frame
// hugs the picture, so a portrait or ultra-wide image looks like itself.
// Where it sits comes from carousel.js, animated between places.
Item {
    id: root

    // The wallpaper ({ path, kind, … }) and its index in the list.
    property var item: null
    property int itemIndex: 0
    property int current: 0
    property string style: "flat"
    property real cardW: 600
    property real cardH: 340
    signal picked(int index)

    readonly property int d: itemIndex - current
    readonly property var place: C.place(style, d, cardW)
    readonly property bool middle: d === 0

    width: cardW
    height: cardH
    x: (parent ? parent.width : 0) / 2 - width / 2 + place.x
    y: (parent ? parent.height : 0) / 2 - height / 2 + place.y
    z: place.z
    scale: place.scale
    rotation: place.rot
    opacity: place.opacity
    visible: opacity > 0.01

    readonly property int moveMs: Settings.reduceMotion ? 0 : 340 / Settings.motionSpeed
    Behavior on x {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }
    Behavior on y {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }
    Behavior on rotation {
        NumberAnimation {
            duration: root.moveMs
            easing.type: Easing.OutQuint
        }
    }
    // The 3D turn (cover flow) about the card's vertical middle.
    transform: Rotation {
        origin.x: root.width / 2
        origin.y: root.height / 2
        axis {
            x: 0
            y: 1
            z: 0
        }
        angle: root.place.rotY
        Behavior on angle {
            NumberAnimation {
                duration: root.moveMs
                easing.type: Easing.OutQuint
            }
        }
    }
    Behavior on scale {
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

    // The picture's own shape once it has loaded; the card's shape until then.
    readonly property real aspect: still.status === Image.Ready && still.implicitHeight > 0
        ? still.implicitWidth / still.implicitHeight : cardW / cardH
    readonly property real frameW: aspect >= cardW / cardH ? cardW : cardH * aspect
    readonly property real frameH: aspect >= cardW / cardH ? cardW / aspect : cardH

    RectangularShadow {
        anchors.fill: frame
        radius: frame.radius
        blur: 36
        spread: 2
        offset.y: 10
        color: Qt.rgba(0, 0, 0, root.middle ? 0.55 : 0.4)
    }

    ClippingRectangle {
        id: frame
        anchors.centerIn: parent
        width: root.frameW
        height: root.frameH
        radius: Theme.corner(14)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.85)

        // Small, so a long folder scrolls lightly.
        Image {
            id: still
            anchors.fill: parent
            source: picture.url
            sourceSize.width: 512
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: !moving.visible
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                }
            }
        }

        // GIFs play only in the middle card.
        Loader {
            id: moving
            anchors.fill: parent
            active: root.middle && picture.animated
            visible: active && item && item.status === Image.Ready
            sourceComponent: AnimatedImage {
                source: picture.url
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        // Not loaded yet, or unreadable: an icon instead of a blank box.
        Text {
            anchors.centerIn: parent
            visible: still.status !== Image.Ready
            text: still.status === Image.Error ? String.fromCodePoint(0xF0976) : String.fromCodePoint(0xF02E9)
            color: Theme.subtext
            font.family: Theme.iconFont
            font.pixelSize: 40
            opacity: 0.6
        }
    }

    // Cards behind the middle one are darker (deck).
    Rectangle {
        anchors.fill: frame
        radius: frame.radius
        color: "black"
        opacity: root.place.dim
        Behavior on opacity {
            NumberAnimation {
                duration: root.moveMs
            }
        }
    }

    // A hairline edge; the accent while the pointer is on the middle one,
    // since clicking it sets it.
    Rectangle {
        anchors.fill: frame
        radius: frame.radius
        color: "transparent"
        border.width: root.middle && mouse.containsMouse ? 2 : 1
        border.color: root.middle && mouse.containsMouse ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)
    }

    // The wallpaper on the desktop now.
    Rectangle {
        visible: root.item !== null && root.item.path === Wallpaper.current
        anchors.left: frame.left
        anchors.top: frame.top
        anchors.margins: 10
        width: inUse.implicitWidth + 16
        height: 24
        radius: 12
        color: Theme.accent

        Text {
            id: inUse
            anchors.centerIn: parent
            text: "In use"
            color: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            font.weight: Font.DemiBold
        }
    }

    // What kind of file it is, when it isn't a plain picture.
    Rectangle {
        visible: root.item !== null && root.item.kind !== "image"
        anchors.right: frame.right
        anchors.bottom: frame.bottom
        anchors.margins: 10
        width: badge.implicitWidth + 16
        height: 24
        radius: 12
        color: Qt.rgba(0, 0, 0, 0.6)

        Text {
            id: badge
            anchors.centerIn: parent
            text: root.item?.kind === "video" ? "Video" : "GIF"
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: frame
        enabled: C.visible(root.style, root.d)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(root.itemIndex)
    }
}
