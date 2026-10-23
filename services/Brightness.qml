pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/osd.js" as O

// Screen brightness through brightnessctl. `level` is 0..1, -1 until read
// (or on machines without a backlight).
Singleton {
    id: root

    property real level: -1
    readonly property bool available: level >= 0
    // Emitted after each change has been applied and read back.
    signal changed

    // Steps that arrive while brightnessctl is still running (a held key)
    // are added up and applied together, instead of being lost.
    property real pending: 0

    function step(delta: real) {
        pending += delta;
        if (!setter.running)
            applyPending();
    }

    // A slider being dragged: only the latest position matters, so a level
    // set while brightnessctl runs replaces any earlier one.
    property real target: -1

    function set(level: real) {
        target = Math.max(0.01, Math.min(1, level));
        pending = 0;
        if (!setter.running)
            applyPending();
    }

    function applyPending() {
        if (target >= 0) {
            const percent = Math.round(target * 100) + "%";
            target = -1;
            setter.command = ["brightnessctl", "-m", "-c", "backlight", "--min-value=1", "set", percent];
            setter.running = true;
            return;
        }
        if (pending === 0)
            return;
        const percent = Math.round(Math.abs(pending) * 100) + "%" + (pending > 0 ? "+" : "-");
        pending = 0;
        // --min-value: stepping down never turns the screen fully off.
        setter.command = ["brightnessctl", "-m", "-c", "backlight", "--min-value=1", "set", percent];
        setter.running = true;
    }

    // Prints the device line (with the new value) after setting it.
    Process {
        id: setter
        stdout: StdioCollector {
            onStreamFinished: {
                const level = O.brightness(text.split("\n")[0]);
                if (level >= 0)
                    root.level = level;
                root.changed();
            }
        }
        onExited: root.applyPending()
    }

    Process {
        id: reader
        command: ["brightnessctl", "-m", "-c", "backlight"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.level = O.brightness(text.split("\n")[0])
        }
    }
}
