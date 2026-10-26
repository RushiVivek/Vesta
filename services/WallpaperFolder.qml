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
    // Another folder: the old one is gone at once, not when the new one arrives.
    onFolderKeyChanged: {
        listed = [];
        hues = ({});
        items = [];
        error = "";
        list();
    }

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

    // The same files in the same order: the list is left alone, so nothing
    // that shows it starts over.
    function same(a: var, b: var): bool {
        return a.length === b.length && a.every((it, i) => it.path === b[i].path && it.mtime === b[i].mtime);
    }

    function resort() {
        const next = W.sortItems(listed, sort, hues);
        if (!same(items, next))
            items = next;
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

    // The file whose hue is being worked out, and whether its job is still
    // open (closed once, by exit or by the process stopping without one).
    property var current: null
    property bool hueBusy: false

    // True when a file was started.
    function nextHue(): bool {
        if (sort !== "colour" || hueBusy)
            return false;
        const it = listed.find(i => cache[keyOf(i)] === undefined);
        if (!it)
            return false;
        current = it;
        hueBusy = true;
        // A file that takes over 10 s counts as unreadable.
        hueProc.command = ["sh", "-c", 'timeout 10 ffmpeg -nostdin -loglevel error -i "$1" -frames:v 1 -vf scale=1:1 -f rawvideo -pix_fmt rgb24 - 2>/dev/null | od -An -tu1 -N3', "sh", it.path];
        hueProc.running = true;
        return true;
    }

    // Records the result for the current file and goes on to the next; the
    // cache is saved when none is left.
    function hueDone(text: string) {
        if (!hueBusy)
            return;
        hueBusy = false;
        const c = text.trim().split(/\s+/).map(Number);
        const next = Object.assign({}, cache);
        next[keyOf(current)] = c.length === 3 && c.every(n => n >= 0 && n <= 255) ? W.hueOf(c[0], c[1], c[2]) : false;
        cache = next;
        settle.restart();
        if (!nextHue())
            save();
    }

    Process {
        id: hueProc
        stdout: StdioCollector {
            id: hueOut
        }
        onExited: root.hueDone(hueOut.text)
        // No exit is reported when it can't start: give up on that file.
        onRunningChanged: {
            if (!running)
                Qt.callLater(() => {
                    if (!hueProc.running)
                        root.hueDone("");
                });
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
        }
    }

    // Through the file, not a command line, which has a size limit.
    function save() {
        hueView.setText(JSON.stringify(cache) + "\n");
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", Paths.cacheDir + "/wallpaper"]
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
        mkdir.running = true;
        list();
    }
}
