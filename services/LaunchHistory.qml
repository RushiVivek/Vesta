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

    function load() {
        try {
            record = L.normalizeHistory(JSON.parse(file.text()));
        } catch (e) {
            record = ({});
        }
    }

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
