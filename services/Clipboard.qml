pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/clipboard.js" as Cl

// The clipboard history, kept by cliphist. While the phone is installed,
// Vesta runs the two watchers that feed it: `wl-paste --watch cliphist
// store` (every copy, text or picture) and `wl-clip-persist` (a copy
// outlives the app it came from). These are the only things here that run
// while the phone is closed; the list itself is read when the Clipboard app
// opens and after each change, never on a timer.
//
// Pasting: copy the item, let the phone get out of the way, wait until the
// window you were in has the keyboard again, then press Ctrl+V for it
// (Ctrl+Shift+V in a terminal). If that window is gone or doesn't get the
// keyboard back within 1.5 s, nothing is typed; the item stays copied.
Singleton {
    id: root

    readonly property bool wanted: Registry.components.indexOf("phone") !== -1
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/vesta/clip"

    // [{ id, line, text, image }], newest first.
    property var items: []
    // A paste is under way.
    property bool busy: false

    function refresh() {
        if (lister.running) {
            again = true;
            return;
        }
        lister.running = true;
    }
    property bool again: false

    // Copies an item, nothing more.
    function copy(id: string) {
        run(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id], null);
    }

    // Enter: copies it and lets the phone go, so you paste yourself.
    function copyAndLeave(id: string) {
        run(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id], () => PhonePanel.letGo());
    }

    // A click: copies it and pastes it into the window you were in.
    function paste(id: string) {
        if (busy)
            return;
        busy = true;
        const centre = PhonePanel.centre;
        target = centre ? Windows.active : PhonePanel.prev;
        run(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id], () => {
            PhonePanel.letGo();
            waitedMs = 0;
            settled = false;
            waiter.start();
        });
    }
    property string target: ""
    property int waitedMs: 0
    property bool settled: false

    function remove(item: var) {
        run(["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", item.line], null);
    }

    function clear() {
        run(["cliphist", "wipe"], null);
        run(["rm", "-rf", "--", cacheDir], () => {
            decoded = ({});
        });
    }

    // A picture item's thumbnail as a file URL, once decoded; "" until then
    // (and the decode is queued).
    property var decoded: ({})
    function thumb(item: var): string {
        const path = Cl.thumbPath(cacheDir, item);
        if (path === "")
            return "";
        if (decoded[item.id])
            return "file://" + path;
        if (!pendingThumbs[item.id]) {
            pendingThumbs[item.id] = true;
            run(["sh", "-c", 'mkdir -p -- "$(dirname "$2")" && cliphist decode "$1" > "$2"', "sh", item.id, path], () => {
                const d = Object.assign({}, decoded);
                d[item.id] = true;
                decoded = d;
            }, true);
        }
        return "";
    }
    property var pendingThumbs: ({})

    // ── Commands, one at a time ──

    property var queue: []

    // `then` runs after it finishes; `quiet` jobs don't re-read the list.
    function run(argv: var, then: var, quiet: bool) {
        queue = queue.concat([{ argv: argv, then: then, quiet: quiet === true }]);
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
        onExited: {
            const job = worker.job;
            if (job.then)
                job.then();
            if (!job.quiet && root.queue.length === 0)
                root.refresh();
            Qt.callLater(root.next);
        }
    }

    Process {
        id: lister
        command: ["cliphist", "list", "-preview-width", "200"]
        stdout: StdioCollector {
            id: listed
        }
        onExited: {
            root.items = Cl.parseList(listed.text);
            if (root.again) {
                root.again = false;
                root.refresh();
            }
        }
    }

    // Waits for the window to have the keyboard back, then a moment more
    // for it to settle, then pastes. Gives up after 1.5 s.
    Timer {
        id: waiter
        interval: 40
        repeat: true
        property int settleLeft: 0
        onTriggered: {
            root.waitedMs += interval;
            const live = Windows.list.map(w => w.address);
            const back = Cl.pasteTarget(root.target, live) !== "" && !PhonePanel.centreDrawn
                && Windows.active === root.target;
            if (!root.settled) {
                if (back) {
                    root.settled = true;
                    settleLeft = 120;
                } else if (root.waitedMs >= 1500) {
                    stop();
                    root.busy = false;
                }
                return;
            }
            settleLeft -= interval;
            if (settleLeft > 0)
                return;
            stop();
            if (back) {
                const w = Windows.list.find(w => w.address === root.target);
                Quickshell.execDetached(Cl.pasteKey(w?.appClass ?? ""));
            }
            root.busy = false;
        }
    }

    // ── The watchers ──

    component Watcher: Process {
        id: watcher
        property var exits: []
        property bool gaveUp: false
        running: root.wanted && !gaveUp
        onExited: {
            const now = Date.now();
            exits = exits.filter(t => now - t < 60000).concat([now]);
            if (exits.length >= 5) {
                gaveUp = true;
                console.warn("Clipboard: " + command[0] + " keeps stopping; not starting it again");
            } else {
                restart.start();
            }
        }
        property Timer restart: Timer {
            interval: 2000
            onTriggered: if (root.wanted && !watcher.gaveUp)
                watcher.running = true
        }
    }

    Watcher {
        command: ["wl-paste", "--watch", "cliphist", "store"]
    }
    Watcher {
        command: ["wl-clip-persist", "--clipboard", "regular"]
    }
}
