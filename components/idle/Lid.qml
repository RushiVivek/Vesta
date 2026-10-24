import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import qs.services
import "../../services/lib/idle.js" as I

// The lid. Vesta takes it over from logind (a "block" inhibitor on the lid
// switch while the shell runs; logind's own handling comes back when it
// stops) so that closing it locks first, can hibernate, and does nothing
// while an external monitor is connected or "Lid stays awake" is on.
Item {
    id: root

    property bool closed: false

    // Any monitor besides the built-in panel (eDP-*). It counts as gone only
    // after 10 s without it: docks and some screens drop for a moment on
    // wake or when they power down, and that mustn't sleep a docked laptop.
    readonly property bool externalNow: Hyprland.monitors.values.some(m => !m.name.startsWith("eDP"))
    property bool external: externalNow
    onExternalNowChanged: {
        if (externalNow) {
            gone.stop();
            external = true;
        } else {
            gone.restart();
        }
    }
    Timer {
        id: gone
        interval: 10000
        onTriggered: root.external = root.externalNow
    }

    readonly property string decision: I.lidDecision({ closed: root.closed, external: root.external, lidStaysAwake: Caffeine.lidStaysAwake })

    // Like logind's HoldoffTimeoutSec: a closed lid doesn't sleep in the
    // first 30 s after the shell starts or the machine wakes (the monitor
    // list may still be filling in); it locks, and sleeps after if it's
    // still closed then.
    Timer {
        id: holdoff
        interval: 30000
        running: true
        onTriggered: root.act()
    }
    Connections {
        target: Session
        function onWoke() {
            holdoff.restart();
        }
    }

    // Act once per change, not on every re-evaluation.
    onDecisionChanged: act()

    function act() {
        if (decision === "lock") {
            Session.lock();
        } else if (decision === "lock-sleep") {
            if (holdoff.running)
                Session.lock();
            else
                Session.sleep(Settings.lidAction, () => root.decision === "lock-sleep");
        }
    }

    // Dies with the shell (setpriv --pdeathsig), so a crash hands the lid
    // straight back to logind.
    // Only while a lock can be shown: without darwan logind keeps the lid,
    // so closing it still suspends.
    Process {
        running: Session.canLock
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=Vesta",
            "--why=Vesta handles the lid", "setpriv", "--pdeathsig", "TERM", "sleep", "infinity"]
    }

    // The lid's state from UPower: read once, then followed through its
    // PropertiesChanged signals (restarted if the monitor exits).
    Process {
        id: read
        running: true
        command: ["busctl", "--system", "get-property", "org.freedesktop.UPower", "/org/freedesktop/UPower", "org.freedesktop.UPower", "LidIsClosed"]
        stdout: StdioCollector {
            onStreamFinished: root.closed = text.trim() === "b true"
        }
    }

    Process {
        id: monitor
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.UPower", "--object-path", "/org/freedesktop/UPower"]
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/'LidIsClosed': <(true|false)>/);
                if (m)
                    root.closed = m[1] === "true";
            }
        }
        onExited: restart.start()
    }
    Timer {
        id: restart
        interval: 2000
        onTriggered: {
            monitor.running = true;
            read.running = true;
        }
    }
}
