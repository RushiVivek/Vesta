pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/idle.js" as Idle
import "lib/power.js" as Power

// Locking and sleeping: what components/idle does when the time comes.
//
// Test hooks, so no test ever locks or sleeps the real session:
//   VESTA_LOCK_COMMAND   runs (through sh -c) instead of every Darwan lock
//   VESTA_SLEEP_COMMAND  runs with "suspend"/"hibernate" appended instead
//                        of the sleep command
//   VESTA_POWER_COMMAND  runs with "shutdown"/"reboot"/"logout" appended
//                        instead of ending the session
// The sleep command is Settings.suspendCommand / hibernateCommand (default
// systemctl suspend / systemctl hibernate).
Singleton {
    id: root

    readonly property string testLock: Quickshell.env("VESTA_LOCK_COMMAND") ?? ""
    readonly property string testSleep: Quickshell.env("VESTA_SLEEP_COMMAND") ?? ""
    readonly property string testPower: Quickshell.env("VESTA_POWER_COMMAND") ?? ""

    function lockCommand(args) {
        return testLock !== "" ? ["sh", "-c", testLock] : ["darwan"].concat(args);
    }

    function lock() {
        Quickshell.execDetached(lockCommand(["lock"]));
    }

    // The idle lock step: the screensaver, which Darwan then locks.
    function saver() {
        Quickshell.execDetached(lockCommand(["saver"]));
    }

    // Whether a lock can be shown at all: darwan installed (or the test
    // hook). Without it nothing sleeps, since nothing could lock first.
    property bool canLock: testLock !== ""
    Process {
        running: root.testLock === ""
        command: ["sh", "-c", "command -v darwan"]
        onExited: code => {
            root.canLock = code === 0;
            if (!root.canLock)
                console.warn("idle: darwan not found; Vesta can't lock, so it won't sleep either");
        }
    }

    // Lock for sleeping, then call `done(ok)`: ok once the lock is up, not ok
    // when it couldn't be shown. `darwan lock` returns once its lock
    // supervisor runs (it waits 1.5 s to see it didn't die) and fails on a
    // bad config or theme; half a second more lets the lock reach the
    // screen. --for-sleep shows a black lock at once and loads the theme
    // after wake. A lock that never answers counts as failed after 10 s.
    property var waiting: []

    function lockThen(done) {
        if (!canLock) {
            Qt.callLater(() => done(false));
            return;
        }
        waiting.push(done);
        if (!locker.running && !settle.running) {
            locker.running = true;
            watchdog.restart();
        }
    }

    function finish(ok: bool) {
        watchdog.stop();
        const callbacks = waiting;
        waiting = [];
        for (const done of callbacks)
            done(ok);
    }

    Process {
        id: locker
        command: root.lockCommand(["lock", "--for-sleep"])
        onExited: code => {
            if (code === 0)
                settle.restart();
            else
                root.finish(false);
        }
    }

    Timer {
        id: settle
        interval: 500
        onTriggered: root.finish(true)
    }

    Timer {
        id: watchdog
        interval: 10000
        onTriggered: {
            locker.running = false;
            root.finish(false);
        }
    }

    // "suspend" or "hibernate" (anything else: nothing), always locked first
    // and never without the lock. `stillWanted`, if given, is asked once the
    // lock is up: the mouse may have moved, the lid opened or a charger come
    // in meanwhile, and then the sleep is called off.
    function sleep(action: string, stillWanted) {
        if (action !== "suspend" && action !== "hibernate")
            return;
        lockThen(ok => {
            if (!ok) {
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Vesta", "Couldn't lock the screen",
                    "So the computer isn't going to " + action + ". Check `darwan lock` in a terminal."]);
                return;
            }
            if (stillWanted && !stillWanted())
                return;
            Quickshell.execDetached(Idle.sleepCommand(action, Settings, testSleep));
        });
    }

    // "shutdown", "reboot" or "logout" (anything else: nothing), with the
    // command from Settings (default: through hyprshutdown).
    function end(action: string) {
        const command = Power.endCommand(action, Settings, testPower);
        if (command)
            Quickshell.execDetached(command);
    }

    function screens(on: bool) {
        Hypr.dispatch('hl.dsp.dpms({ action = "' + (on ? "on" : "off") + '" })');
    }

    // After waking: tell Darwan (so its screensaver doesn't come straight
    // back) and turn the screens on.
    // Emitted after every wake (Lid holds off for a while after one).
    signal woke

    function resumed() {
        if (testLock === "")
            Quickshell.execDetached(["darwan", "resumed"]);
        screens(true);
        woke();
    }
}
