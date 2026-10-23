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

    property var installed: undefined

    readonly property var components: R.select(R.ALL_COMPONENTS, installed?.components, [])
    readonly property var modes: R.select(R.ALL_MODES, installed?.modes, ["normal"])

    FileView {
        path: Quickshell.shellDir + "/installed.json"
        // Read synchronously: shell.qml decides what to load from this at startup.
        blockLoading: true
        // Absent when running from the repo; that's expected, not an error.
        printErrors: false
        onLoaded: {
            try {
                root.installed = JSON.parse(text());
            } catch (e) {
                console.warn("installed.json is not valid JSON, loading everything:", e);
                root.installed = undefined;
            }
        }
        onLoadFailed: root.installed = undefined
    }
}
