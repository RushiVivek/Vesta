pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "lib/capture.js" as Ca
import "lib/notes.js" as N

// Screenshots: the whole focused monitor, a region you draw, or a window you
// pick, with grim and slurp. Saved to the screenshots folder
// (~/Pictures/Screenshots or the one set in Settings → Phone), copied to the
// clipboard, and announced. A phone in the middle of the screen gets out of
// the way first; a docked one is in the picture. Esc in slurp cancels
// without a trace.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: N.expandDir(Settings.screenshotsFolder, home, home + "/Pictures/Screenshots")

    property bool busy: false
    signal saved(string path)

    property string mode: ""
    property string file: ""

    // "screen", "region" or "window".
    function take(how: string) {
        if (busy || ["screen", "region", "window"].indexOf(how) === -1)
            return;
        busy = true;
        mode = how;
        PhonePanel.outOfWay(() => step(["sh", "-c", 'mkdir -p -- "$1" && ls -1A -- "$1"', "sh", dir], "", (code, out) => {
            if (code !== 0)
                return fail("Can't make " + dir);
            file = dir + "/" + Ca.fileName("Screenshot", "png", new Date(), out.split("\n"));
            if (mode === "screen")
                return shoot(["grim", "-o", Hyprland.focusedMonitor?.name ?? "", file]);
            const rects = mode === "window" ? Ca.windowRects(windows(), Hyprland.monitors.values.map(m => m.activeWorkspace?.id ?? 0)) : "";
            step(mode === "window" ? ["slurp", "-r"] : ["slurp", "-d"], rects, (code, out) => {
                if (code !== 0 || out.trim() === "") {
                    busy = false; // cancelled
                    return;
                }
                shoot(["grim", "-g", out.trim(), file]);
            });
        }));
    }

    // Every window in global coordinates.
    function windows(): var {
        return Windows.list.filter(w => w.shown).map(w => {
            const o = Windows.monitorOrigin(w.monitor);
            return { x: w.x + o.x, y: w.y + o.y, w: w.w, h: w.h, title: w.title, workspace: w.workspace };
        });
    }

    function shoot(argv: var) {
        step(argv, "", (code, out, err) => {
            if (code !== 0)
                return fail(err.trim().split("\n").pop() || "grim failed");
            step(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", file], "", () => {
                Quickshell.execDetached(["notify-send", "-a", "Vesta", "-i", file, "Screenshot saved", file.slice(file.lastIndexOf("/") + 1)]);
                busy = false;
                saved(file);
            });
        });
    }

    function fail(why: string) {
        Quickshell.execDetached(["notify-send", "-a", "Vesta", "-u", "critical", "Screenshot failed", why]);
        busy = false;
    }

    // ── One command at a time ──

    property var then: null

    function step(argv: var, input: string, after: var) {
        then = after;
        proc.command = argv;
        proc.stdinEnabled = input !== "";
        proc.running = true;
        if (input !== "") {
            proc.write(input);
            proc.stdinEnabled = false;
        }
    }

    Process {
        id: proc
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            const f = root.then;
            root.then = null;
            if (f)
                f(code, out.text, err.text);
        }
    }
}
