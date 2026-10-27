import QtQuick
import QtQuick.Window
import qs.core

// The full-screen live preview behind the picker: the wallpaper drawn the way
// its Fit says, on black like awww's bars, dimmed so the controls read. The
// picker draws it itself and never runs the wallpaper command while browsing.
// A new wallpaper fades in over the old one once it has loaded, so flipping
// fast never flashes black.
Rectangle {
    id: root

    property string path
    // fill, fit, stretch or center.
    property string fit: "fill"
    property real dim: 0.35
    // "3840×2160" once the wallpaper showing has loaded, else "".
    readonly property string resolution: {
        const l = layers.itemAt(front);
        return l && l.path === root.path && l.ready ? l.resolution : "";
    }

    color: "black"

    readonly property int fillMode: fit === "fit" ? Image.PreserveAspectFit : fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop

    // Which of the two layers is in front.
    property int front: 0

    // Holding a key flips through many: only the one stopped on loads. The
    // first picture after opening loads at once.
    onPathChanged: {
        const f = layers.itemAt(front);
        if (f && f.path === "")
            load();
        else
            settle.restart();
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
            opacity: root.front === index ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Settings.reduceMotion ? 0 : 220 / Settings.motionSpeed
                    easing.type: Easing.InOutQuad
                }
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

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dim
    }
}
