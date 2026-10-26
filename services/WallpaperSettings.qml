pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// The wallpaper picker's choices, in ~/.config/vesta/wallpaper.json. The file
// is read as plain JSON (not a JsonAdapter, whose fixed typed properties can't
// hold hand-edited junk) and cleaned by W.normalize, so a bad key never
// crashes anything. Vesta always writes the cleaned object back. Hand edits
// apply live.
Singleton {
    id: root

    // What the file said; anything unreadable counts as empty.
    property var raw: ({})
    // The settings, every key valid.
    readonly property var s: W.normalize(raw)
    // The active profile's folder, with ~ expanded.
    readonly property string activeFolder: {
        const p = s.profiles.find(q => q.name === s.activeProfile);
        return W.expandHome(p ? p.folder : s.profiles[0].folder, Quickshell.env("HOME"));
    }
    // False until the file has been read.
    property bool ready: false

    // Change one key; the whole file is rewritten cleaned.
    function set(key: string, value: var) {
        const next = W.normalize(raw);
        next[key] = value;
        write(W.normalize(next));
    }

    function write(obj: var) {
        raw = obj;
        file.setText(JSON.stringify(obj, null, 4) + "\n");
    }

    FileView {
        id: file
        path: Paths.configDir + "/wallpaper.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.raw = JSON.parse(text());
            } catch (e) {
                // Mid-edit or broken: use the defaults, leave the file alone.
                root.raw = ({});
            }
            root.ready = true;
        }
        // First run: write the defaults so the user has a file to edit.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.write(W.normalize({}));
            root.ready = true;
        }
    }
}
