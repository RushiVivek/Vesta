pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// Sets the wallpaper. Steps run in order and stop at the first failure: the
// user's command (sh -c), then the two ~/.cache/current_wallpaper* symlinks,
// then matugen in the background. One set runs at a time; one asked for
// meanwhile waits, and only the latest waiting one runs. It draws nothing and
// knows no window: the component closes the picker on `done`.
Singleton {
    id: root

    // The wallpaper in use (the resolved current_wallpaper_source), "" if none.
    readonly property string current: _current
    property string _current: ""

    // The set that is running ({ path, fit, stage } or null) and the one
    // waiting behind it. The stage is "check", "cmd", "still" or "link": each
    // step only acts in its own stage, so none can run out of order.
    property var active: null
    property var queued: null
    readonly property bool busy: active !== null

    signal failed(string message)
    signal done(string path)
    signal stillReady(string path)
    signal kept(string name, string profile)

    readonly property string home: Quickshell.env("HOME")
    readonly property string stillDir: Paths.cacheDir + "/wallpaper/stills"

    // Anything but light is dark; read when it's needed.
    function modeNow(): string {
        return Settings.scheme === "light" ? "light" : "dark";
    }

    // ── setting ──

    // `fit` empty means the wallpaper's own saved fit, else the default one.
    function set(path: string, fit: string) {
        const job = { path: path, fit: fit === "" ? WallpaperState.fitOf(path) : fit, stage: "check" };
        if (active) {
            queued = job;
            return;
        }
        active = job;
        checker.command = ["test", "-f", job.path];
        checker.running = true;
    }

    // Step 0: the file is there; if not, the command never runs.
    Process {
        id: checker
        onExited: code => {
            if (!root.active || root.active.stage !== "check")
                return;
            if (code !== 0) {
                root.finish(root.active.path + " not found");
                return;
            }
            root.active.stage = "cmd";
            cmd.command = ["sh", "-c", W.commandFor(WallpaperSettings.s.wallpaperCommand, root.active.path, root.active.fit)];
            cmd.running = true;
        }
    }

    // Ends the running set, then starts the one that was waiting.
    function finish(message: string) {
        const job = active;
        active = null;
        if (message !== "") {
            console.warn("Wallpaper: " + message);
            failed(message);
        } else {
            // done follows once `current` has been read again.
            doneFor = job.path;
            readCurrent();
        }
        if (queued) {
            const next = queued;
            queued = null;
            set(next.path, next.fit);
        }
    }

    // Step 1: the user's command.
    Process {
        id: cmd
        stderr: StdioCollector {
            id: cmdErr
        }
        onExited: code => {
            if (!root.active || root.active.stage !== "cmd")
                return;
            if (code !== 0) {
                const tail = cmdErr.text.trim().split("\n").slice(-3).join("\n");
                root.finish(tail !== "" ? tail : "The wallpaper command failed (exit " + code + ")");
            } else {
                root.link();
            }
        }
    }

    // Step 2: the symlinks, once the still exists.
    function link() {
        if (!active)
            return;
        const path = active.path;
        const still = stillOf(path);
        // "" is a video whose still is being made: stillReady / failStill go on.
        if (still === "") {
            active.stage = "still";
            return;
        }
        runLink(path, still);
    }

    function runLink(path: string, still: string) {
        active.stage = "link";
        linker.still = still;
        linker.command = ["sh", "-c", 'ln -sfn -- "$1" "$HOME/.cache/current_wallpaper_source" && ln -sfn -- "$2" "$HOME/.cache/current_wallpaper"', "sh", path, still];
        linker.running = true;
    }

    Process {
        id: linker
        property string still: ""
        onExited: code => {
            if (!root.active || root.active.stage !== "link")
                return;
            if (code !== 0) {
                root.finish("Couldn't update the current wallpaper links");
                return;
            }
            // Step 3: the colours, in the background.
            root.matugen(still);
            root.finish("");
        }
    }

    onStillReady: path => {
        if (active && active.stage === "still" && active.path === path)
            runLink(path, stillOf(path));
    }

    function failStill(path: string) {
        if (active && active.stage === "still" && active.path === path)
            finish("Couldn't make a still of the video");
    }

    // ── matugen ──

    // Detached, at the lowest priority, and only when matugen is installed.
    // --source-color-index keeps it from asking which colour to use.
    function matugen(still: string) {
        Quickshell.execDetached(["sh", "-c", 'command -v matugen >/dev/null && exec nice -n 19 matugen image "$1" -m "$2" --source-color-index 0', "sh", still, modeNow()]);
    }

    // The colours again for the current wallpaper, in the current mode. Does
    // nothing when no wallpaper has been set.
    function rematugen() {
        Quickshell.execDetached(["sh", "-c", '[ -e "$1" ] && command -v matugen >/dev/null && exec nice -n 19 matugen image "$1" -m "$2" --source-color-index 0', "sh", home + "/.cache/current_wallpaper", modeNow()]);
    }

    // ── current ──

    // The path whose `done` waits for the next read of `current`.
    property string doneFor: ""
    property bool readAgain: false

    function readCurrent() {
        if (reader.running)
            readAgain = true;
        else
            reader.running = true;
    }

    Process {
        id: reader
        command: ["readlink", "-f", root.home + "/.cache/current_wallpaper_source"]
        stdout: StdioCollector {
            id: readerOut
        }
        onExited: {
            if (root.readAgain) {
                root.readAgain = false;
                running = true;
                return;
            }
            root._current = readerOut.text.trim();
            if (root.doneFor !== "") {
                const p = root.doneFor;
                root.doneFor = "";
                root.done(p);
            }
        }
    }

    // ── random ──

    // A wallpaper from the active folder other than the current one.
    function random() {
        finder.command = ["sh", "-c", 'find "$(readlink -f "$1")" -maxdepth 1 -type f -print0', "sh", WallpaperSettings.activeFolder];
        finder.running = true;
    }

    Process {
        id: finder
        stdout: StdioCollector {
            id: finderOut
        }
        onExited: {
            const all = finderOut.text.split("\0").filter(p => p !== "" && W.isWallpaper(p.split("/").pop()));
            const others = all.filter(p => p !== root.current);
            if (others.length === 0) {
                const m = (all.length === 0 ? "No wallpapers in " : "No other wallpaper in ") + WallpaperSettings.activeFolder;
                console.warn("Wallpaper: " + m);
                root.failed(m);
                return;
            }
            root.set(others[Math.floor(Math.random() * others.length)], "");
        }
    }

    // ── keep ──

    // Copies a wallpaper into a profile's folder, never over another file.
    // { item, profile, folder }, or null. `item` is { name, path } or, for a
    // remote one, { name, url }.
    property var keeping: null

    // `after(path)`, if given, runs once the copy is in place.
    function keep(item: var, profileName: string, after: var) {
        start(item, profileName, null, after);
    }

    // A remote wallpaper into the active profile's folder, then `then(path)`
    // with the file it is now (see start).
    function fetch(item: var, then: var) {
        start(item, WallpaperSettings.s.activeProfile, then);
    }

    function start(item: var, profileName: string, then: var, after: var) {
        const p = WallpaperSettings.s.profiles.find(q => q.name === profileName);
        if (keeping || !item || !p) {
            failed(keeping ? "Still keeping the last one" : "No such profile");
            return;
        }
        const folder = W.expandHome(p.folder, home);
        keeping = { item: item, profile: profileName, folder: folder, then: then, after: after };
        const remote = item.url !== undefined;
        // A remote one already placed in this profile isn't fetched again.
        const known = remote ? WallpaperState.remoteFile(profileName, item.url) : "";
        // The download goes to a hidden temp file in the folder first. A free
        // name is then taken with mv -n (so a file made meanwhile is never
        // overwritten); a taken name with the same contents means it's already
        // there (exit 3); one with different contents goes to the next free
        // "name (2).ext". The final path is printed.
        copier.command = ["sh", "-c", 'dir=$1; name=$2; src=$3; mode=$4; known=$5\n'
            + 'if [ -n "$known" ] && [ -e "$known" ]; then printf %s "$known"; exit 3; fi\n'
            + 'mkdir -p -- "$dir" && tmp=$(mktemp "$dir/.keep.XXXXXX") || exit 1\n'
            + 'trap \'rm -f "$tmp"\' EXIT\n'
            + 'if [ "$mode" = url ]; then curl -fL --max-time 120 -o "$tmp" --url "$src"; else cp -- "$src" "$tmp"; fi || exit 1\n'
            + 'chmod 644 "$tmp"\n'
            + 'stem=${name%.*}; ext=""; case $name in *.*) ext=.${name##*.};; esac\n'
            + 'cand=$name; n=1\n'
            + 'while [ $n -lt 500 ]; do\n'
            + '  if [ ! -e "$dir/$cand" ]; then\n'
            + '    mv -n -- "$tmp" "$dir/$cand"\n'
            + '    if [ ! -e "$tmp" ]; then printf %s "$dir/$cand"; exit 0; fi\n'
            + '  fi\n'
            + '  if [ -e "$dir/$cand" ] && cmp -s -- "$tmp" "$dir/$cand"; then printf %s "$dir/$cand"; exit 3; fi\n'
            + '  n=$((n + 1)); cand="$stem ($n)$ext"\n'
            + 'done\n'
            + 'exit 1', "sh",
            folder, item.name, remote ? item.url : item.path, remote ? "url" : "file", known];
        copier.running = true;
    }

    function endKeep(message: string, path: string, already: bool) {
        const job = keeping;
        keeping = null;
        if (message !== "") {
            console.warn("Wallpaper: " + message);
            failed(message);
            return;
        }
        // Where this remote one is in this profile, for its heart and the next Set.
        if (job.item.url !== undefined)
            WallpaperState.setRemoteFile(job.profile, job.item.url, path);
        if (job.then) {
            job.then(path);
        } else if (already) {
            failed("Already kept in " + job.profile);
        } else {
            kept(job.item.name, job.profile);
            if (job.after)
                job.after(path);
        }
    }

    Process {
        id: copier
        stdout: StdioCollector {
            id: copierOut
        }
        onExited: code => {
            const job = root.keeping;
            if (!job)
                return;
            const path = copierOut.text;
            if ((code === 0 || code === 3) && path !== "")
                root.endKeep("", path, code === 3);
            else
                root.endKeep(job.then ? "Couldn't download " + job.item.name : "Couldn't keep it in " + job.profile, "", false);
        }
    }

    // ── video stills ──

    // The still files that exist, so asking again is cheap.
    property var stills: ({})
    // Videos waiting for ffmpeg, the first being made now.
    property var stillQueue: []

    function stillPath(path: string): string {
        return stillDir + "/" + Qt.md5(path) + ".jpg";
    }

    // The picture for a file: itself for anything but a video; for a video its
    // cached still, or "" while ffmpeg makes it (stillReady follows).
    function stillOf(path: string): string {
        if (!W.isVideo(path))
            return path;
        const out = stillPath(path);
        if (stills[out])
            return out;
        if (stillQueue.indexOf(path) < 0) {
            stillQueue = stillQueue.concat([path]);
            nextStill();
        }
        return "";
    }

    function nextStill() {
        if (ffmpeg.running || stillQueue.length === 0)
            return;
        const path = stillQueue[0];
        ffmpeg.path = path;
        ffmpeg.command = ["sh", "-c", 'mkdir -p "$3" && ffmpeg -nostdin -loglevel error -y -ss 0 -i "$1" -frames:v 1 "$2" && [ -s "$2" ] || { rm -f "$2"; exit 1; }', "sh", path, stillPath(path), stillDir];
        ffmpeg.running = true;
    }

    Process {
        id: ffmpeg
        property string path: ""
        onExited: code => {
            const p = path;
            root.stillQueue = root.stillQueue.filter(q => q !== p);
            if (code === 0) {
                const next = Object.assign({}, root.stills);
                next[root.stillPath(p)] = true;
                root.stills = next;
                root.stillReady(p);
            } else {
                console.warn("Wallpaper: ffmpeg couldn't make a still of " + p);
                root.failStill(p);
            }
            root.nextStill();
        }
    }

    // What's already in the stills folder.
    Process {
        id: scan
        command: ["sh", "-c", 'ls -1 "$1" 2>/dev/null', "sh", root.stillDir]
        stdout: StdioCollector {
            id: scanOut
        }
        onExited: {
            const next = Object.assign({}, root.stills);
            for (const f of scanOut.text.split("\n")) {
                if (f.endsWith(".jpg"))
                    next[root.stillDir + "/" + f] = true;
            }
            root.stills = next;
        }
    }

    Component.onCompleted: {
        scan.running = true;
        readCurrent();
    }
}
