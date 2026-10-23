pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Locking and sleeping: what components/idle does when the time comes.
//
// Test hooks, so no test ever locks or sleeps the real session:
//   VESTA_LOCK_COMMAND   runs (through sh -c) instead of every Darwan lock
//   VESTA_SLEEP_COMMAND  runs with "suspend"/"hibernate" appended instead
//                        of systemctl
Singleton {
    id: root

    readonly property string testLock: Quickshell.env("VESTA_LOCK_COMMAND") ?? ""
    readonly property string testSleep: Quickshell.env("VESTA_SLEEP_COMMAND") ?? ""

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

    // Lock for sleeping and call `done` once the lock is up. `darwan lock`
    // returns once its lock supervisor is running (it waits 1.5 s to see it
    // didn't die); half a second more lets the lock reach the screen.
    // --for-sleep shows a black lock at once and loads the theme after wake.
    property var waiting: []

    function lockThen(done) {
        waiting.push(done);
        if (!locker.running && !settle.running)
            locker.running = true;
    }

    Process {
        id: locker
        command: root.lockCommand(["lock", "--for-sleep"])
        onExited: settle.restart()
    }

    Timer {
        id: settle
        interval: 500
        onTriggered: {
            const callbacks = root.waiting;
            root.waiting = [];
            for (const done of callbacks)
                done();
        }
    }

    // "suspend" or "hibernate", always locked first.
    function sleep(action: string) {
        const kind = action === "hibernate" ? "hibernate" : "suspend";
        lockThen(() => Quickshell.execDetached(testSleep !== ""
            ? ["sh", "-c", testSleep + " " + kind]
            : ["systemctl", kind]));
    }

    function screens(on: bool) {
        Hypr.dispatch('hl.dsp.dpms({ action = "' + (on ? "on" : "off") + '" })');
    }

    // After waking: tell Darwan (so its screensaver doesn't come straight
    // back) and turn the screens on.
    function resumed() {
        if (testLock === "")
            Quickshell.execDetached(["darwan", "resumed"]);
        screens(true);
    }
}
