pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "lib/capture.js" as Ca
import "lib/notes.js" as N

// Screen recording with gpu-screen-recorder: the focused monitor or a region
// you draw, with the desktop's sound and/or the microphone (Settings), to
// ~/Videos/Recordings (or the folder set in Settings → Phone). While it
// records, the bar shows a red timer; stop() (or a click on it) ends it and
// the file is finished properly. If the shell goes away mid-recording, the
// recorder is stopped the same way.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: N.expandDir(Settings.recordingsFolder, home, home + "/Videos/Recordings")

    property bool recording: false
    // Getting ready (folder, region) before recording starts.
    property bool starting: false
    property real startedAt: 0
    property string file: ""
    signal saved(string path)

    // "screen" or "region".
    function start(target: string) {
        if (recording || starting || ["screen", "region"].indexOf(target) === -1)
            return;
        starting = true;
        PhonePanel.outOfWay(() => step(["sh", "-c", 'mkdir -p -- "$1" && ls -1A -- "$1"', "sh", dir], (code, out) => {
            if (code !== 0)
                return failed("Can't make " + dir);
            file = dir + "/" + Ca.fileName("Recording", "mp4", new Date(), out.split("\n"));
            if (target === "screen")
                return begin(Hyprland.focusedMonitor?.name ?? "", "");
            step(["slurp", "-d", "-f", "%wx%h+%x+%y"], (code, out) => {
                if (code !== 0 || out.trim() === "") {
                    starting = false; // cancelled
                    return;
                }
                begin("region", out.trim());
            });
        }));
    }

    function stop() {
        if (recording)
            rec.signal(2); // SIGINT: finishes the file
    }

    function toggle() {
        if (recording)
            stop();
        else
            start("screen");
    }

    function begin(target: string, geometry: string) {
        rec.command = ["setpriv", "--pdeathsig", "INT", "--"].concat(Ca.recorderArgs(target, geometry, file, Settings.recordMic, Settings.recordDesktop));
        rec.running = true;
        startedAt = Date.now();
        recording = true;
        starting = false;
    }

    function failed(why: string) {
        Quickshell.execDetached(["notify-send", "-a", "Vesta", "-u", "critical", "Recording failed", why]);
        starting = false;
    }

    Process {
        id: rec
        stderr: StdioCollector {
            id: recErr
        }
        onExited: code => {
            root.recording = false;
            if (code === 0) {
                Quickshell.execDetached(["notify-send", "-a", "Vesta", "Recording saved", root.file.slice(root.file.lastIndexOf("/") + 1)]);
                root.saved(root.file);
            } else {
                root.failed(recErr.text.trim().split("\n").pop() || "gpu-screen-recorder stopped (" + code + ")");
            }
        }
    }

    // ── Getting ready, one command at a time ──

    property var then: null

    function step(argv: var, after: var) {
        then = after;
        proc.command = argv;
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            const f = root.then;
            root.then = null;
            if (f)
                f(code, out.text);
        }
    }
}
