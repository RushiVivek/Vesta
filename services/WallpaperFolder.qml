pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// The wallpapers in the active profile's folder, sorted the way the settings
// say, and the ones of them the profile has favourited. Listed again when the
// profile changes and when the picker opens (no file watch). Colour order
// needs each file's average hue: those are worked out one file at a time in
// the background, only while the sort is "colour", and kept in hues.json.
Singleton {
    id: root

    // [{ path, name, mtime, size, kind }], sorted.
    property var items: []
    // The items the active profile has hearted, in the same order.
    readonly property var favourites: items.filter(it => WallpaperState.isFavourite(WallpaperSettings.s.activeProfile, it.path))
    // "missing" (no such folder), "empty" (no wallpapers) or "".
    property string error: ""

    // The folder as listed, unsorted.
    property var listed: []
    // Hues of the listed files by path: { path: { h, s } } (no entry = none).
    property var hues: ({})
    // Everything known, by path|mtime: { h, s }, or false for a file that
    // couldn't be read (not tried again until its mtime changes).
    property var cache: ({})

    readonly property string sort: WallpaperSettings.s.sort
    readonly property string folderKey: WallpaperSettings.s.activeProfile + "|" + WallpaperSettings.activeFolder
    readonly property string hueFile: Paths.cacheDir + "/wallpaper/hues.json"

    onSortChanged: {
        resort();
        nextHue();
    }
    onFolderKeyChanged: list()

    Connections {
        target: WallpaperPanel

        function onOpenChanged(): void {
            if (WallpaperPanel.open)
                root.list();
        }
    }

    // Settings arrive after start-up.
    Connections {
        target: WallpaperSettings

        function onReadyChanged(): void {
            root.list();
        }
    }

    function resort() {
        items = W.sortItems(listed, sort, hues);
    }

    // ── listing ──

    // A list asked for while one runs is done once that one ends.
    property bool relist: false

    function list() {
        if (!WallpaperSettings.ready)
            return;
        if (lister.running) {
            relist = true;
            return;
        }
        lister.command = ["sh", "-c", 'f=$(readlink -f -- "$1") && [ -d "$f" ] || exit 3; exec find "$f" -maxdepth 1 -type f -printf "%p\\t%T@\\t%s\\0"', "sh", WallpaperSettings.activeFolder];
        lister.running = true;
    }

    Process {
        id: lister
        stdout: StdioCollector {
            id: listerOut
        }
        onExited: code => {
            if (root.relist) {
                root.relist = false;
                root.list();
                return;
            }
            if (code !== 0) {
                root.listed = [];
                root.error = "missing";
            } else {
                root.listed = root.parse(listerOut.text);
                root.error = root.listed.length === 0 ? "empty" : "";
            }
            root.pick();
            root.resort();
            root.nextHue();
        }
    }

    // find's records are path TAB mtime TAB size; a path may hold a tab, so
    // read from the right.
    function parse(text: string): var {
        const out = [];
        for (const rec of text.split("\0")) {
            const b = rec.lastIndexOf("\t");
            const a = rec.lastIndexOf("\t", b - 1);
            if (a < 0)
                continue;
            const path = rec.slice(0, a);
            const name = path.slice(path.lastIndexOf("/") + 1);
            if (name.startsWith(".") || !W.isWallpaper(name))
                continue;
            out.push({
                path: path,
                name: name,
                mtime: parseFloat(rec.slice(a + 1, b)) || 0,
                size: parseInt(rec.slice(b + 1)) || 0,
                kind: W.isVideo(name) ? "video" : W.isAnimated(name) ? "animated" : "image"
            });
        }
        return out;
    }

    // ── hues ──

    function keyOf(it: var): string {
        return it.path + "|" + it.mtime;
    }

    // The hues of the listed files that the cache knows.
    function pick() {
        const h = ({});
        for (const it of listed) {
            const c = cache[keyOf(it)];
            if (c)
                h[it.path] = c;
        }
        hues = h;
    }

    // The file whose hue is being worked out.
    property var current: null

    function nextHue() {
        if (sort !== "colour" || hueProc.running)
            return;
        const it = listed.find(i => cache[keyOf(i)] === undefined);
        if (!it)
            return;
        current = it;
        hueProc.command = ["sh", "-c", 'ffmpeg -nostdin -loglevel error -i "$1" -frames:v 1 -vf scale=1:1 -f rawvideo -pix_fmt rgb24 - 2>/dev/null | od -An -tu1 -N3', "sh", it.path];
        hueProc.running = true;
    }

    Process {
        id: hueProc
        stdout: StdioCollector {
            id: hueOut
        }
        onExited: {
            const it = root.current;
            const c = hueOut.text.trim().split(/\s+/).map(Number);
            const next = Object.assign({}, root.cache);
            next[root.keyOf(it)] = c.length === 3 && c.every(n => n >= 0 && n <= 255) ? W.hueOf(c[0], c[1], c[2]) : false;
            root.cache = next;
            settle.restart();
            root.nextHue();
        }
    }

    // New hues re-sort once things go quiet, so the list doesn't jump on
    // every file; the cache is saved then too.
    Timer {
        id: settle
        interval: 300
        onTriggered: {
            root.pick();
            root.resort();
            root.save();
        }
    }

    property bool saveAgain: false

    function save() {
        if (saver.running) {
            saveAgain = true;
            return;
        }
        saver.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1.tmp" && mv "$1.tmp" "$1"', "sh", hueFile, JSON.stringify(cache)];
        saver.running = true;
    }

    Process {
        id: saver
        onExited: {
            if (root.saveAgain) {
                root.saveAgain = false;
                root.save();
            }
        }
    }

    // Read before the first save, so a save never drops what was there.
    FileView {
        id: hueView
        path: root.hueFile
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        try {
            const v = JSON.parse(hueView.text());
            if (v && typeof v === "object" && !Array.isArray(v)) {
                const c = ({});
                for (const k in v) {
                    const x = v[k];
                    if (x === false || (x && typeof x.h === "number" && typeof x.s === "number"))
                        c[k] = x;
                }
                cache = c;
            }
        } catch (e) {
            // No cache yet, or an unreadable one: start empty.
        }
        list();
    }
}
