pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "../core/lib/modes.js" as M
import "lib/modelook.js" as L

// What a mode changes outside Vesta's own drawing: the apps' colours
// (matugen), the wallpaper and the cursor (Hyprland and GTK). The decisions
// are in lib/modelook.js; this runs them. The state file remembers the
// user's own wallpaper and GTK cursor and which mode's look is on the
// desktop, so a crash or restart mid-mode still puts everything back.
// (Borders are the mode's hyprLua, handled by Hypr.)
Singleton {
    id: root

    property var state: L.parseState(stateFile.text())
    property bool started: false

    FileView {
        id: stateFile
        path: Paths.stateDir + "/mode-look.json"
        blockLoading: true
        printErrors: false
    }

    function save(next) {
        state = next;
        stateFile.setText(JSON.stringify(next, null, 4) + "\n");
    }

    // Each installed mode's outside-look keys, Normal's where it sets none.
    function defs() {
        const out = {};
        for (const name of Mode.names)
            out[name] = {
                matugen: M.resolve(Mode.defs, name, "matugen") ?? null,
                wallpapers: M.resolve(Mode.defs, name, "wallpapers") ?? null,
                cursor: M.resolve(Mode.defs, name, "cursor") ?? null
            };
        return out;
    }

    // The user's Hyprland cursor is what Hyprland started with.
    function now(gtkCursor: string): var {
        return {
            wallpaper: Wallpaper.current,
            gtkCursor: gtkCursor,
            home: Quickshell.env("HOME"),
            userCursor: {
                theme: Quickshell.env("XCURSOR_THEME") || Quickshell.env("HYPRCURSOR_THEME") || "Adwaita",
                size: parseInt(Quickshell.env("XCURSOR_SIZE")) || 24
            }
        };
    }

    function transition(prev: string, next: string, gtkCursor: string) {
        const r = L.transition(state, prev, next, defs(), now(gtkCursor));
        save(r.state);
        run(r.actions);
    }

    // Reads gsettings' cursor theme, then calls then(theme). Calls made
    // during a read share its result, in order, so quick switches all run.
    property var gtkWaiting: []

    function withGtkCursor(then: var) {
        gtkWaiting = gtkWaiting.concat([then]);
        gtkRead.running = true;
    }

    Process {
        id: gtkRead
        command: ["gsettings", "get", "org.gnome.desktop.interface", "cursor-theme"]
        stdout: StdioCollector {
            id: gtkOut
        }
        onExited: code => {
            const waiting = root.gtkWaiting;
            root.gtkWaiting = [];
            const theme = code === 0 ? L.gsettingsString(gtkOut.text) : "";
            for (const f of waiting)
                f(theme);
        }
    }

    // Startup, once the modes, the settings and the current wallpaper are in.
    // A look still on the desktop from another mode (a crash, or the mode
    // changed while Vesta was off) is switched away like a normal switch;
    // otherwise only the cursor goes back on (Hyprland doesn't keep it).
    readonly property bool canStart: Mode.ready && Wallpaper.ready
    onCanStartChanged: start()
    Component.onCompleted: start()

    function start() {
        if (started || !canStart)
            return;
        started = true;
        withGtkCursor(gtk => {
            if (state.applied !== Mode.current)
                transition(state.applied, Mode.current, gtk);
            else
                run(L.reapply(defs(), Mode.current, now(gtk)));
        });
    }

    Connections {
        target: Mode
        // Before startup the switch is left to start(), which compares the
        // state file with the mode then.
        function onSwitched(prev, next) {
            if (root.started)
                root.withGtkCursor(gtk => root.transition(root.state.applied, next, gtk));
        }
    }

    Connections {
        target: Wallpaper
        function onDone(path) {
            if (root.started)
                root.save(L.recordWallpaper(root.state, Mode.current, path));
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.started)
                root.run(L.reapply(root.defs(), Mode.current, root.now("")));
        }
    }

    // ── running actions ──

    // Order matters: the mode's matugenJson is queued before its wallpaper
    // is set, and Wallpaper.fixedColours already reads the new mode (Mode.current
    // changes before `switched`), so the set never makes image colours over it.
    function run(actions: var) {
        for (const a of actions) {
            if (a[0] === "matugenJson")
                Wallpaper.matugenJson(a[1]);
            else if (a[0] === "matugenImage")
                Wallpaper.rematugen();
            else if (a[0] === "wallpaper")
                Wallpaper.set(a[1], "");
            else if (a[0] === "hyprCursor")
                exec(["hyprctl", "setcursor", a[1], String(a[2])]);
            else if (a[0] === "gtkCursor")
                exec(["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", a[1]]);
        }
    }

    // Commands one at a time, in order; a failure is logged, never fatal.
    property var commands: []

    function exec(cmd: var) {
        commands = commands.concat([cmd]);
        if (!proc.running)
            next();
    }

    function next() {
        if (commands.length === 0)
            return;
        proc.command = commands[0];
        commands = commands.slice(1);
        proc.running = true;
    }

    Process {
        id: proc
        onExited: code => {
            if (code !== 0)
                console.warn("ModeLook: " + command.join(" ") + " failed (exit " + code + ")");
            root.next();
        }
    }
}
