pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/launcher.js" as L

// The launcher's "last used" record: { row id: ms timestamp }, in
// ~/.local/state/vesta/launcher-history.json, shared by both forms and kept
// across restarts. Junk in the file counts as no entry, never as an error.
Singleton {
    id: root

    property var record: ({})

    // `id` was just used (an app, a command, a toggle, a page).
    function use(id: string) {
        const next = L.recordUse(record, id, Date.now());
        if (next === record)
            return;
        record = next;
        file.setText(JSON.stringify(next, null, 4) + "\n");
    }

    // A file that isn't valid JSON keeps what was loaded (a hand edit
    // mid-way); found that way at startup, it's copied to .bad first, since
    // the next launch rewrites the file.
    function load() {
        const text = file.text();
        const next = L.parseHistory(text, record);
        if (next === record && text.trim() !== "") {
            console.warn("launcher: launcher-history.json isn't valid JSON; keeping what was loaded");
            if (!loaded)
                Quickshell.execDetached(["cp", file.path, file.path + ".bad"]);
        }
        record = next;
        loaded = true;
    }

    property bool loaded: false

    // Read before anything can be recorded, so a write never drops entries
    // that weren't loaded yet. Missing (first run) is expected.
    FileView {
        id: file
        path: Paths.stateDir + "/launcher-history.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: {
            reload();
            root.load();
        }
    }

    Component.onCompleted: load()
}
