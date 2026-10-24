import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Talks to logind: locks when asked (`loginctl lock-session`, SUPER+L), and
// locks before every sleep, whoever started it. For the latter it holds a
// "delay" sleep inhibitor: logind waits (up to 5 s) for it to be released,
// which happens once the lock is up.
Item {
    id: root

    // hypridle answers lock-session and locks before sleep when it runs.
    property bool standDown: false

    // This session's object path, e.g. /org/freedesktop/login1/session/_32.
    property string sessionPath: ""
    // The inhibitor is let go while a sleep is under way, taken back after.
    property bool holding: true

    Process {
        running: true
        command: ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
            "org.freedesktop.login1.Manager", "GetSession", "s", Quickshell.env("XDG_SESSION_ID") ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/"(\/org\/freedesktop\/login1\/session\/[^"]+)"/);
                root.sessionPath = m ? m[1] : "";
            }
        }
    }

    // One line per signal, e.g.
    //   /org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()
    //   /org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)
    // Restarted if it ever exits.
    Process {
        id: monitor
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: line => root.handle(line)
        }
        onExited: restart.start()
    }
    Timer {
        id: restart
        interval: 2000
        onTriggered: monitor.running = true
    }

    // Counts sleeps, so a lock that only comes up after the machine already
    // woke (it took longer than logind's 5 s) can't drop the inhibitor for
    // the next sleep.
    property int sleeps: 0

    function handle(line: string) {
        // Waking is always handled, even while hypridle stands in: the
        // inhibitor must come back.
        if (line.indexOf(".Manager.PrepareForSleep (false") !== -1) {
            root.sleeps++;
            root.holding = true;
            if (!root.standDown)
                Session.resumed();
            return;
        }
        if (root.standDown)
            return;
        if (sessionPath !== "" && line.startsWith(sessionPath + ":") && line.indexOf(".Session.Lock ") !== -1) {
            Session.lock();
        } else if (line.indexOf(".Manager.PrepareForSleep (true") !== -1) {
            // Let the sleep go once locked; if the lock failed, let it go
            // anyway (logind would after 5 s regardless) — Session has said
            // so in a notification for its own sleeps.
            const sleep = root.sleeps;
            Session.lockThen(ok => {
                if (sleep === root.sleeps)
                    root.holding = false;
            });
        }
    }

    // setpriv --pdeathsig: the inhibitor (and the sleep holding it) die with
    // the shell, even if it crashes. Otherwise a stale one would make every
    // sleep wait its full 5 s.
    Process {
        running: root.holding && !root.standDown
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay", "--who=Vesta",
            "--why=Lock before sleep", "setpriv", "--pdeathsig", "TERM", "sleep", "infinity"]
    }
}
