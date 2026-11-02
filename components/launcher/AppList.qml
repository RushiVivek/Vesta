import QtQuick
import Quickshell

// Every app and every app action as launcher rows, for both forms. Made at
// startup: Quickshell only starts reading the desktop files when the list is
// first asked for, so asking early means the first open isn't empty.
QtObject {
    readonly property var entries: DesktopEntries.applications.values

    // { id: "app:<entry id>", kind: "App", name, extra, entry }
    readonly property var apps: entries.map(e => ({
        id: "app:" + e.id, kind: "App", name: e.name, extra: [e.genericName].concat(e.keywords), entry: e
    }))

    // An action shares its app's id: using it counts as using the app.
    readonly property var actions: {
        const out = [];
        for (const e of entries) {
            for (const a of e.actions)
                out.push({ id: "app:" + e.id, kind: "Action", name: e.name + ": " + a.name, extra: [], entry: e, action: a });
        }
        return out;
    }
}
