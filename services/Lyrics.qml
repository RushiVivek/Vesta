pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/lyrics.js" as L

// The lyrics of the song Media shows. Looked up only while something shows
// them (`wantedBy` > 0), in order: the song file's own tags, a .lrc file
// beside it, the cache of earlier online answers, then lrclib.net (unless
// the Fetch lyrics online setting is off). Word-by-word timing beats
// line timing, which beats plain text: local lyrics without word timing are
// still checked against the online ones, and the better wins (the local
// ones on a tie). One step runs at a time; an answer for a song that's no
// longer playing is dropped.
Singleton {
    id: root

    // How many screens show lyrics (each adds 1 while it's up).
    property int wantedBy: 0
    readonly property bool wanted: wantedBy > 0
    // "idle" (nothing asked), "looking", "found" or "none".
    property string state: "idle"
    property var lines: []
    property bool synced: false
    // Synced lyrics that can follow the song (the player says where it is);
    // otherwise they're shown as plain text.
    readonly property bool timed: L.timed(synced, Media.positionKnown)
    // The line being sung, -1 before the first (and when not timed).
    readonly property int current: timed ? L.lineAt(lines, Media.position) : -1

    readonly property string key: L.trackKey(Media.artist, Media.title, Media.album)
    readonly property string cacheFile: Paths.cacheDir + "/lyrics/" + Qt.md5(key) + ".json"

    // The lookup in progress: { key, step, path, cache, best }.
    property var job: null
    // The song the shown lyrics belong to.
    property string shownKey: ""

    onKeyChanged: refresh()
    onWantedChanged: refresh()

    function refresh() {
        if (!wanted || key === shownKey && (state === "found" || state === "none"))
            return;
        if (Media.title === "") {
            show("", "");
            state = "idle";
            return;
        }
        state = "looking";
        lines = [];
        synced = false;
        if (job)
            return; // the running step sees the key moved on and starts again
        start();
    }

    function start() {
        const path = L.fileFromUrl(Media.url);
        job = { key: key, path: path, cache: cacheFile, step: "", best: "" };
        if (path !== "")
            // "file:" keeps ffprobe to the file protocol whatever the name says.
            run("tags", ["ffprobe", "-v", "quiet", "-show_entries", "format_tags", "-of", "json", "-i", "file:" + path]);
        else
            run("cache", ["cat", "--", job.cache]);
    }

    function run(step: string, argv: var) {
        job.step = step;
        proc.command = argv;
        proc.running = true;
    }

    function show(text: string, forKey: string) {
        const r = L.parseLrc(text);
        lines = text.trim() === "" ? [] : r.lines;
        synced = lines.length > 0 && r.synced;
        state = lines.length > 0 ? "found" : "none";
        shownKey = forKey;
    }

    function saveCache(file: string, text: string) {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p -- "$(dirname -- "$1")" && printf %s "$2" > "$1"',
            "sh", file, L.cacheEntry(text, Date.now())]);
    }

    // Keeps the better of what the lookup has and `text`.
    function consider(text: string) {
        if (L.rank(text) > L.rank(job.best))
            job.best = text;
    }

    function stepDone(code: int, outText: string) {
        const j = job;
        if (j.key !== key) {
            job = null;
            if (wanted)
                refresh();
            return;
        }
        const text = code === 0 ? outText : "";
        if (j.step === "tags") {
            consider(L.fromTags(text));
            if (L.rank(j.best) === 3)
                return finish(j);
            run("lrc", ["cat", "--", L.lrcPathFor(j.path)]);
        } else if (j.step === "lrc") {
            consider(text);
            if (L.rank(j.best) === 3)
                return finish(j);
            run("cache", ["cat", "--", j.cache]);
        } else if (j.step === "cache") {
            const cached = L.cacheText(text, Date.now());
            if (cached !== null) {
                consider(cached);
                return finish(j);
            }
            const url = L.lrclibUrl(Media.artist, Media.title, Media.album, Media.length);
            if (!Settings.lyricsOnline || url === "")
                return finish(j);
            run("online", ["curl", "-sS", "--proto", "=https", "--max-time", "10", "-A", "Vesta shell",
                "-w", "\n%{http_code}", "--url", url]);
        } else if (j.step === "online") {
            const r = L.lrclibReply(text);
            if (r.remember)
                saveCache(j.cache, r.text);
            consider(r.text);
            finish(j);
        }
    }

    function finish(j: var) {
        job = null;
        show(j.best, j.key);
    }

    Process {
        id: proc
        stdout: StdioCollector {
            id: out
        }
        onExited: code => root.stepDone(code, out.text)
    }
}
