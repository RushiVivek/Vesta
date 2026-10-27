import QtQuick
import qs.services
import "../../services/lib/wallpaper.js" as W

// What to draw for a wallpaper file: the file itself, or for a video its
// still, which is "" until ffmpeg has made it (then it fills in). A remote
// wallpaper's path is its thumbnail's address, shown as it is. A GitHub
// one's is the image's raw address: it shows as its small preview once that
// is made (asked for while this exists), so the full image is never loaded.
QtObject {
    id: root

    property string path
    readonly property bool remote: path.indexOf("https://") === 0
    readonly property bool github: path.indexOf(GithubWallpapers.rawPrefix) === 0
    readonly property bool video: !remote && W.isVideo(path)
    // Played by AnimatedImage: GIFs, and WebP (which may be animated; a
    // still one shows fine there too).
    readonly property bool animated: !remote && (W.isAnimated(path) || W.ext(path) === "webp")
    property string still: ""
    // The preview file of a GitHub image, "" until it exists.
    property string preview: ""
    // The GitHub address this has asked a preview for.
    property string asked: ""
    readonly property string url: github ? (preview === "" ? "" : W.fileUrl(preview)) : remote ? path : W.fileUrl(still)

    // Set by hand, not bound: stillOf queues ffmpeg, which a binding mustn't do.
    function refresh() {
        const wantUrl = github ? path : "";
        if (asked !== wantUrl) {
            if (asked !== "")
                GithubWallpapers.drop(asked);
            asked = wantUrl;
            if (asked !== "")
                GithubWallpapers.want(asked);
        }
        preview = github ? GithubWallpapers.previewOf(path) : "";
        still = path === "" || remote ? "" : Wallpaper.stillOf(path);
    }

    onPathChanged: refresh()
    Component.onCompleted: refresh()
    Component.onDestruction: {
        if (asked !== "")
            GithubWallpapers.drop(asked);
    }

    property Connections ready: Connections {
        target: Wallpaper

        function onStillReady(p: string): void {
            if (p === root.path)
                root.refresh();
        }
    }

    property Connections made: Connections {
        target: GithubWallpapers

        function onPreviewReady(url: string): void {
            if (url === root.path)
                root.preview = GithubWallpapers.previewOf(url);
        }
    }
}
