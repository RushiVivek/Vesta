pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/osd.js" as O

// Caps Lock / Num Lock state, as Hyprland sees it. Read on demand: the key
// press that toggles them is what asks for a refresh.
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false
    // Emitted once a refresh has the new state.
    signal refreshed

    function refresh() {
        devices.running = true;
    }

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const state = O.locks(text);
                root.capsLock = state.capsLock;
                root.numLock = state.numLock;
                root.refreshed();
            }
        }
    }
}
