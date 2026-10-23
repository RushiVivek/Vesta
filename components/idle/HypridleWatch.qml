import QtQuick
import Quickshell.Io

// Whether hypridle is running. If it is, it does the idle steps, the lock
// on `loginctl lock-session` and the lock before sleep, and Vesta's own
// step aside so the two don't fight. Checked every 30 s, so starting or
// stopping hypridle later is noticed.
Item {
    id: root

    property bool running: false

    onRunningChanged: if (running) console.warn("idle: hypridle is running; Vesta leaves idle and locking to it")

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: check.running = true
    }

    Process {
        id: check
        command: ["pgrep", "-x", "hypridle"]
        onExited: code => root.running = code === 0
    }
}
