import QtQuick
import qs.services
import "../../services/lib/wallpaper.js" as W

// What to draw for a wallpaper file: the file itself, or for a video its
// still, which is "" until ffmpeg has made it (then it fills in).
QtObject {
    id: root

    property string path
    readonly property bool video: W.isVideo(path)
    readonly property bool animated: W.isAnimated(path)
    property string still: ""
    readonly property string url: W.fileUrl(still)

    // Set by hand, not bound: stillOf queues ffmpeg, which a binding mustn't do.
    function refresh() {
        still = path === "" ? "" : Wallpaper.stillOf(path);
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
