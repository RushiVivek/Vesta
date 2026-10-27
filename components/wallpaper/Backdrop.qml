import QtQuick
import QtQuick.Window
import qs.core

// The full-screen live preview behind the picker: the wallpaper drawn the way
// its Fit says, on black like awww's bars, dimmed so the controls read. The
// picker draws it itself and never runs the wallpaper command while browsing.
// A new wallpaper fades in over the old one once it has loaded, so flipping
// fast never flashes black. A remote one's small preview (`lowPath`, the
// card's picture) shows at once, over the old one, until its full picture is
// in.
Rectangle {
    id: root

    property string path
    // The small picture to show while `path` loads ("" for none: a file).
    property string lowPath
    // "3840x2160", the full picture's size when known: Center draws the
    // small one that big, so the framing doesn't jump when the full one lands.
    property string lowResolution
    // fill, fit, stretch or center.
    property string fit: "fill"
    property real dim: 0.35
    // Quick (the picker hidden, only the wallpaper to look at): loads at once
    // and fades fast.
    property bool quick: false
    // An arrow key held down (auto-repeating): no full picture loads, only
    // the small ones show; the one landed on loads when it's let go.
    property bool holding: false
    // The width the cards load their small pictures at, so the backdrop's
    // copy of one is the card's (no second download).
    property int lowWidth: 512
    readonly property int fade: Settings.reduceMotion ? 0 : (quick ? 80 : 220) / Settings.motionSpeed
    // "3840×2160" once the wallpaper showing has loaded, else "".
    readonly property string resolution: {
        const l = layers.itemAt(front);
        return l && l.path === root.path && l.ready ? l.resolution : "";
    }

    color: "black"

    readonly property int fillMode: fit === "fit" ? Image.PreserveAspectFit : fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop

    // Which of the two layers is in front.
    property int front: 0

    // Holding a key flips through many: only the one stopped on loads (after
    // the settle, or when the held key is let go). The first picture after
    // opening loads at once, and so does every single press when quick.
    onPathChanged: {
        const f = layers.itemAt(front);
        if (holding && path !== "") {
            settle.stop();
        } else if (quick || (f && f.path === "")) {
            settle.stop();
            load();
        } else {
            settle.restart();
        }
    }
    onHoldingChanged: {
        if (!holding)
            load();
    }
    Timer {
        id: settle
        interval: 90
        onTriggered: root.load()
    }

    function load() {
        // Nothing to show: both layers let go of their pictures.
        if (path === "") {
            for (let i = 0; i < layers.count; i++) {
                // (Still being made at startup.)
                const l = layers.itemAt(i);
                if (l)
                    l.path = "";
            }
            return;
        }
        const back = 1 - front;
        const f = layers.itemAt(front);
        const b = layers.itemAt(back);
        if (!f || !b || f.path === path)
            return;
        b.path = path;
        // Shown once it is ready (or failed: then black, not a stale picture).
        // A picture already in memory is ready at once; maybeShow may have
        // brought it forward already, so this sets rather than flips.
        if (b.ready || b.failed)
            front = back;
    }

    Repeater {
        id: layers
        model: 2
        onItemAdded: root.load()

        Item {
            id: layer

            required property int index
            property string path
            // Only once the picture for this path is in, not the one before
            // (a new source can still read Ready for a moment). Both sides
            // compared as QUrl text, so a space or # in a name matches.
            readonly property bool current: loader.item !== null && picture.url !== "" && String(loader.item.source) === String(Qt.resolvedUrl(picture.url))
            readonly property bool ready: current && loader.item.status === Image.Ready
            readonly property bool failed: path === "" || (current && loader.item.status === Image.Error)
            readonly property string resolution: ready ? loader.item.implicitWidth + "×" + loader.item.implicitHeight : ""

            anchors.fill: parent
            clip: true
            // The one for the current path over the small preview, the old
            // one under it.
            z: path === root.path ? 2 : 0
            opacity: root.front === index ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: root.fade
                    easing.type: Easing.InOutQuad
                }
            }

            // Black bars of its own, so the preview under it never shows
            // through them.
            Rectangle {
                anchors.fill: parent
                color: "black"
                visible: layer.ready
            }

            onReadyChanged: maybeShow()
            onFailedChanged: maybeShow()
            function maybeShow() {
                if (index !== root.front && path === root.path && (ready || failed))
                    root.front = index;
            }

            Picture {
                id: picture
                path: layer.path
                full: true
            }

            // Centred and sized by its picture (the Loader follows it): the
            // whole screen for every fit but Center, which is the picture's
            // own size. (Not layer.width: inside an Item, `layer` is the Item's
            // own layer property.)
            Loader {
                id: loader
                anchors.centerIn: parent
                sourceComponent: picture.animated ? moving : still
            }

            Component {
                id: still
                Image {
                    source: picture.url
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    fillMode: root.fillMode
                    width: root.fit === "center" ? implicitWidth / Screen.devicePixelRatio : root.width
                    height: root.fit === "center" ? implicitHeight / Screen.devicePixelRatio : root.height
                }
            }

            Component {
                id: moving
                AnimatedImage {
                    source: picture.url
                    asynchronous: true
                    fillMode: root.fillMode
                    width: root.fit === "center" ? implicitWidth / Screen.devicePixelRatio : root.width
                    height: root.fit === "center" ? implicitHeight / Screen.devicePixelRatio : root.height
                }
            }
        }
    }

    // The small preview of a remote one, drawn the way its Fit says, between
    // the old picture and the loading one; shown only once it is in itself.
    Item {
        anchors.fill: parent
        clip: true
        z: 1
        visible: root.lowPath !== "" && low.status === Image.Ready && low.source !== "" && String(low.source) === String(Qt.resolvedUrl(lowPicture.url))

        Picture {
            id: lowPicture
            path: root.lowPath
        }

        // The full picture's size, when known, for Center.
        readonly property var size: {
            const m = /^(\d+)x(\d+)$/.exec(root.lowResolution);
            return m ? { w: Number(m[1]) / Screen.devicePixelRatio, h: Number(m[2]) / Screen.devicePixelRatio } : null;
        }

        Image {
            id: low
            anchors.centerIn: parent
            // The card's size, so the card's copy is used.
            source: lowPicture.url
            sourceSize.width: root.lowWidth
            asynchronous: true
            smooth: true
            // Center with the full size known: stretched to it (the shapes
            // agree); unknown: like Fill (root.fillMode for center), never
            // pulled out of shape.
            fillMode: root.fit === "center" && parent.size ? Image.Stretch : root.fillMode
            width: root.fit === "center" && parent.size ? parent.size.w : root.width
            height: root.fit === "center" && parent.size ? parent.size.h : root.height
        }
    }

    Rectangle {
        anchors.fill: parent
        z: 3
        color: "black"
        opacity: root.dim
    }
}
