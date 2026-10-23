pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/registry.js" as R

// Which components and modes this copy of the shell has.
// install.sh writes installed.json next to shell.qml; running straight from
// the repo there is no such file, so everything is available.
Singleton {
    id: root

    // Read synchronously (text() blocks until loaded): shell.qml decides
    // what to load from this at startup, and an async read would briefly
    // look like "everything installed" and start loading all of it.
    readonly property var installed: {
        const text = file.text();
        if (text === "")
            return undefined;
        try {
            return JSON.parse(text);
        } catch (e) {
            console.warn("installed.json is not valid JSON, loading everything:", e);
            return undefined;
        }
    }

    readonly property var components: R.select(R.ALL_COMPONENTS, installed?.components, [])
    readonly property var modes: R.select(R.ALL_MODES, installed?.modes, ["normal"])

    FileView {
        id: file
        path: Quickshell.shellDir + "/installed.json"
        blockLoading: true
        // Absent when running from the repo; that's expected, not an error.
        printErrors: false
    }
}
