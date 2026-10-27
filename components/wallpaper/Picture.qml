import QtQuick
import qs.services
import "../../services/lib/wallpaper.js" as W

// What to draw for a wallpaper file: the file itself, or for a video its
// still, which is "" until ffmpeg has made it (then it fills in). A remote
// wallpaper's path is its thumbnail's address, shown as it is.
QtObject {
    id: root

    property string path
    readonly property bool remote: path.indexOf("https://") === 0
    readonly property bool video: !remote && W.isVideo(path)
    // Played by AnimatedImage: GIFs, and WebP (which may be animated; a
    // still one shows fine there too).
    readonly property bool animated: !remote && (W.isAnimated(path) || W.ext(path) === "webp")
    property string still: ""
    readonly property string url: remote ? path : W.fileUrl(still)

    // Set by hand, not bound: stillOf queues ffmpeg, which a binding mustn't do.
    function refresh() {
        still = path === "" || remote ? "" : Wallpaper.stillOf(path);
    }

    onPathChanged: refresh()
    Component.onCompleted: refresh()

    property Connections ready: Connections {
        target: Wallpaper

        function onStillReady(p: string): void {
            if (p === root.path)
                root.refresh();
        }
    }
}
