pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// A warmer screen through hyprsunset, which applies the tint for as long as
// it runs. On/off is a setting, so it comes back after a restart.
Singleton {
    id: root

    // 4500 K until Settings lets you choose.
    readonly property int temperature: 4500
    property bool available: false
    readonly property bool on: Settings.nightLight

    function toggle() {
        Settings.nightLight = !Settings.nightLight;
    }

    // hyprsunset outlives the shell (stopping qs doesn't stop it), and a
    // second one can't take over the tint. So any running hyprsunset is
    // stopped first, every time: at start and on every change, then ours
    // starts if night light is on. Vesta owns the night light.
    readonly property bool wanted: available && on
    onWantedChanged: apply()

    function apply() {
        sunset.running = false;
        clear.running = true;
    }

    Process {
        id: clear
        command: ["pkill", "-x", "hyprsunset"]
        onExited: {
            if (root.wanted)
                sunset.running = true;
        }
    }

    Process {
        id: sunset
        command: ["hyprsunset", "-t", String(root.temperature)]
    }

    // Without hyprsunset there's no night light; the tile hides. Looked for
    // at start, and again whenever quick settings opens while it's still
    // missing, so installing it later shows the tile without a restart.
    Process {
        id: check
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => {
            root.available = code === 0;
            root.apply();
        }
    }

    Connections {
        target: QuickSettings
        function onOpenChanged() {
            if (QuickSettings.open && !root.available && !check.running)
                check.running = true;
        }
    }
}
