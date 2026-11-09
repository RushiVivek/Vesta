pragma Singleton

import QtQuick
import Quickshell
import "lib/modes.js" as M

// The active mode. Loads every installed mode pack once; switching only
// changes `current`, so it's instant and needs no restart.
Singleton {
    id: root

    // name -> ModeDef, for packs that loaded.
    property var defs: ({})
    readonly property var names: Registry.modes.filter(name => name in defs)

    readonly property string current: M.effectiveMode(names, Settings.mode)
    readonly property var def: defs[current] ?? null
    readonly property var colors: M.resolve(defs, current, "colors")

    // Not emitted at startup: what's active then is applied by whoever
    // starts up (see Hypr), not treated as a change.
    signal switched(string prev, string next)

    // A ModeDef key for the active mode, Normal's when the mode leaves it
    // unset; null for none.
    function resolved(key: string): var {
        return M.resolve(defs, current, key) ?? null;
    }

    function choreography(kind: string): Component {
        return M.resolve(defs, current, "choreographies", kind) ?? null;
    }

    // How the active mode draws `role` (see ModeFrame); null for nothing.
    function frame(role: string): Component {
        return M.resolve(defs, current, "frames", role) ?? null;
    }

    // One of the active mode's shape tokens (ModeDef.style); undefined
    // until the packs load.
    function style(key: string): var {
        return M.resolve(defs, current, "style", key);
    }

    function set(name: string): bool {
        if (!(name in defs))
            return false;
        Settings.mode = name;
        return true;
    }

    // `current` reads "normal" until the packs and the settings file have
    // loaded, then jumps to the saved mode. That jump is startup, not a
    // switch, so nothing is emitted for it.
    property bool _packsLoaded: false
    readonly property bool ready: _packsLoaded && Settings.ready
    property string _previous: ""
    onCurrentChanged: {
        if (ready)
            switched(_previous, current);
        _previous = current;
    }

    Component.onCompleted: {
        const loaded = {};
        for (const name of Registry.modes) {
            const component = Qt.createComponent(Qt.resolvedUrl("../modes/" + name + "/ModePack.qml"));
            if (component.status === Component.Ready)
                loaded[name] = component.createObject(root);
            else
                console.warn("mode", name, "failed to load:", component.errorString());
        }
        defs = loaded;
        _packsLoaded = true;
    }
}
