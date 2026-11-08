pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/capture.js" as Ca
import "lib/wallpaper.js" as W

// The Gallery's pictures and recordings: what's in the screenshots and
// recordings folders, newest first (at most 300). Read when the Gallery
// opens and after a new shot or recording while it's open, never on a
// timer. A recording's thumbnail is one frame, made with ffmpeg into
// ~/.cache/vesta/thumbs, one at a time and only for tiles on screen.
// Deleting moves a file to the trash, never deletes it for good.
Singleton {
    id: root

    // [{ path, mtime, video }]
    property var items: []
    // The file shown big ("" = the grid).
    property string viewing: ""
    // Apps showing the gallery right now (only then does it follow new
    // shots). Once nothing shows it, thumbnails still waiting aren't made.
    property int wantedBy: 0
    onWantedByChanged: if (wantedBy <= 0) {
        queue = queue.filter(j => !j.thumb);
        queued = ({});
    }

    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/vesta/thumbs"

    function refresh() {
        if (lister.running) {
            again = true;
            return;
        }
        lister.command = ["sh", "-c", 'for d in "$1" "$2"; do [ -d "$d" ] && find "$d" -maxdepth 1 -type f \\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" -o -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.webm" \\) -printf "%T@\\t%p\\0"; done; true',
            "sh", Screenshots.dir, Recorder.dir];
        lister.running = true;
    }
    property bool again: false

    // A tile's picture as a file URL: a picture is its own file; a
    // recording's frame once it's made ("" until then, and it's queued).
    property var made: ({})
    property var queued: ({})
    function thumb(item: var): string {
        if (!item.video)
            return W.fileUrl(item.path);
        const out = thumbDir + "/" + Qt.md5(item.path + item.mtime) + ".jpg";
        if (made[out])
            return W.fileUrl(out);
        if (!queued[out]) {
            queued[out] = true;
            run(["sh", "-c", 'mkdir -p -- "$(dirname -- "$2")"; [ -s "$2" ] || ffmpeg -nostdin -v error -y -ss 1 -i "$1" -frames:v 1 -vf scale=360:-2 "$2" 2>/dev/null; [ -s "$2" ] || ffmpeg -nostdin -v error -y -ss 0 -i "$1" -frames:v 1 -vf scale=360:-2 "$2"', "sh", item.path, out], code => {
                if (code !== 0)
                    return;
                const m = Object.assign({}, made);
                m[out] = true;
                made = m;
            }, true);
        }
        return "";
    }

    function mimeOf(path: string): string {
        const ext = path.slice(path.lastIndexOf(".") + 1).toLowerCase();
        return ({ png: "image/png", jpg: "image/jpeg", jpeg: "image/jpeg", webp: "image/webp" })[ext] ?? "";
    }

    // Pictures go on the clipboard as pictures; recordings as a file link.
    function copy(path: string) {
        const mime = mimeOf(path);
        if (mime !== "")
            run(["sh", "-c", 'wl-copy --type "$2" < "$1"', "sh", path, mime], null);
        else
            run(["wl-copy", "--type", "text/uri-list", W.fileUrl(path)], null);
    }

    function open(path: string) {
        Quickshell.execDetached(["gio", "open", path]);
    }

    function trash(path: string) {
        if (!items.some(i => i.path === path))
            return;
        if (viewing === path)
            viewing = "";
        run(["gio", "trash", "--", path], () => refresh());
    }

    // ── One command at a time ──

    property var queue: []

    function run(argv: var, then: var, thumb: bool) {
        queue = queue.concat([{ argv: argv, then: then, thumb: thumb === true }]);
        next();
    }

    function next() {
        if (worker.running || queue.length === 0)
            return;
        worker.job = queue[0];
        queue = queue.slice(1);
        worker.command = worker.job.argv;
        worker.running = true;
    }

    Process {
        id: worker
        property var job: null
        onExited: code => {
            if (worker.job?.then)
                worker.job.then(code);
            Qt.callLater(root.next);
        }
    }

    Process {
        id: lister
        stdout: StdioCollector {
            id: listed
        }
        onExited: {
            root.items = Ca.parseGallery(listed.text, 300);
            if (root.again) {
                root.again = false;
                root.refresh();
            }
        }
    }

    Connections {
        target: Screenshots
        function onSaved() {
            if (root.wantedBy > 0)
                root.refresh();
        }
    }
    Connections {
        target: Recorder
        function onSaved() {
            if (root.wantedBy > 0)
                root.refresh();
        }
    }
}
