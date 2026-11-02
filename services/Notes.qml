pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/notes.js" as N

// Notes: Markdown files in one folder (~/.local/share/vesta/notes, or the
// folder set in Settings → Phone), so any editor can open them. The note
// being edited saves itself 600 ms after the last keystroke, and at once
// when you leave it. A note left empty is removed; deleting moves a note to
// the trash, never deletes it for good.
//
// If the open note changes on disk (another editor) while nothing is
// unsaved here, the editor shows the new text (`reloaded`). With unsaved
// typing, the next save wins.
//
// Leaving the editor (PhonePanel's app or sub view moving on) saves the note.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: N.expandDir(Settings.notesFolder, home,
        (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/vesta/notes")

    // [{ path, mtime, head }], newest first.
    property var notes: []

    // The note open in the editor ("" = the list), its text, and whether
    // that text has changes not yet written.
    property string current: ""
    property string text: ""
    property bool dirty: false
    // The note the unsaved typing belongs to.
    property string typedPath: ""
    // The text last written or read, to tell outside changes from our own.
    property string lastSaved: ""
    // Whether the open note's text is known: read from its file, or a new
    // note. Until then typing is ignored and it's never removed.
    property bool known: false

    // The editor's text changed under it (opened, or edited elsewhere).
    signal reloaded(string text)

    onDirChanged: refresh()

    function refresh() {
        if (!Settings.ready)
            return;
        if (lister.running) {
            again = true;
            return;
        }
        lister.command = ["sh", "-c", 'mkdir -p -- "$1" && for f in "$1"/*.md; do [ -f "$f" ] || continue; printf "%s\\t%s\\0" "$f" "$(stat -c %Y -- "$f")"; head -c 400 -- "$f" | tr -d "\\000"; printf "\\0"; done', "sh", dir];
        lister.running = true;
    }
    property bool again: false

    function openNote(path: string) {
        if (!N.isNotePath(path, dir))
            return;
        leave();
        current = path;
        text = "";
        lastSaved = "";
        dirty = false;
        known = false;
        firstLoad = true;
        view.reload();
    }
    property bool firstLoad: false

    // A new, empty note; its file appears once something is typed.
    function newNote() {
        leave();
        current = dir + "/" + N.newName(new Date(), notes.map(n => n.path.slice(dir.length + 1)));
        text = "";
        lastSaved = "";
        dirty = false;
        known = true;
        firstLoad = false;
        reloaded("");
    }

    function edit(t: string) {
        if (current === "" || !known || t === text)
            return;
        text = t;
        dirty = true;
        typedPath = current;
        saveTimer.restart();
    }

    function saveNow() {
        saveTimer.stop();
        if (!dirty)
            return;
        const path = N.saveTarget(current, typedPath);
        dirty = false;
        lastSaved = text;
        if (text.trim() !== "")
            run({ write: path, text: text });
    }

    // Back to the list: saves, and removes the note if it's empty.
    function leave() {
        if (current === "")
            return;
        saveNow();
        if (N.removeOnLeave(text, known))
            run({ argv: ["rm", "-f", "--", current] });
        current = "";
        text = "";
        lastSaved = "";
        typedPath = "";
        known = false;
    }

    function trash(path: string) {
        if (!N.isNotePath(path, dir))
            return;
        if (path === current) {
            saveTimer.stop();
            dirty = false;
            current = "";
            text = "";
            typedPath = "";
        }
        run({ argv: ["gio", "trash", "--", path] });
    }

    // ── Writing, one thing at a time ──

    property var queue: []

    function run(job: var) {
        const target = job.write ?? job.argv[job.argv.length - 1];
        if (!N.isNotePath(target, dir))
            return;
        queue = queue.concat([job]);
        next();
    }

    function next() {
        if (worker.running || queue.length === 0)
            return;
        const job = queue[0];
        queue = queue.slice(1);
        if (job.write !== undefined) {
            worker.command = ["sh", "-c", 'mkdir -p -- "$(dirname -- "$1")" && cat > "$1.tmp" && mv -- "$1.tmp" "$1"', "sh", job.write];
            worker.stdinEnabled = true;
            worker.running = true;
            worker.write(job.text);
            worker.stdinEnabled = false;
        } else {
            worker.command = job.argv;
            worker.running = true;
        }
    }

    Process {
        id: worker
        onExited: {
            if (root.queue.length > 0)
                Qt.callLater(root.next);
            else
                root.refresh();
        }
    }

    Timer {
        id: saveTimer
        interval: 600
        onTriggered: root.saveNow()
    }

    Process {
        id: lister
        stdout: StdioCollector {
            id: listed
        }
        onExited: {
            root.notes = N.parseListing(listed.text).filter(n => N.isNotePath(n.path, root.dir));
            if (root.again) {
                root.again = false;
                root.refresh();
            }
        }
    }

    // The open note, watched for changes from elsewhere.
    FileView {
        id: view
        path: root.current
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const t = text();
            if (root.firstLoad || (!root.dirty && t !== root.lastSaved)) {
                root.firstLoad = false;
                root.known = true;
                root.text = t;
                root.lastSaved = t;
                root.reloaded(t);
            }
        }
    }

    // Leaving the editor any way (back, Esc, home, closing the phone) saves
    // the note, or drops it if it's empty. Pinning keeps it open.
    Connections {
        target: PhonePanel
        function onSubChanged() {
            root.followPhone();
        }
        function onAppChanged() {
            root.followPhone();
        }
    }

    function followPhone() {
        if (current !== "" && !(PhonePanel.app === "notes" && PhonePanel.sub === "edit"))
            leave();
    }

    Connections {
        target: Settings
        function onReadyChanged() {
            root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
