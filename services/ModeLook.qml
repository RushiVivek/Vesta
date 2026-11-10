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

    // Each installed mode's outside-look keys, Normal's where it sets none;
    // the cursor is the one chosen for the mode in Settings, if any.
    function defs() {
        const out = {};
        for (const name of Mode.names)
            out[name] = {
                matugen: M.resolve(Mode.defs, name, "matugen") ?? null,
                wallpapers: M.resolve(Mode.defs, name, "wallpapers") ?? null,
                cursor: M.resolve(Mode.defs, name, "cursor") ?? null
            };
        return L.withChosen(out, Settings.modeCursors);
    }

    // The cursor theme chosen for the current mode ("" = its own).
    readonly property string chosenCursor: {
        const t = Settings.modeCursors?.[Mode.current];
        return typeof t === "string" ? t : "";
    }

    function chooseCursor(theme: string) {
        const next = Object.assign({}, Settings.modeCursors || {});
        if (theme === "")
            delete next[Mode.current];
        else
            next[Mode.current] = theme;
        Settings.modeCursors = next;
    }

    // A new choice (from Settings or a hand edit) goes on at once.
    Connections {
        target: Settings
        function onModeCursorsChanged() {
            if (!root.started)
                return;
            root.withGtkCursor(gtk => {
                const r = L.choose(root.state, Mode.current, root.defs(), root.now(gtk));
                root.save(r.state);
                root.run(r.actions);
            });
        }
    }

    // The cursor size Hyprland's config gives (its env), and the one in use:
    // the Cursor size setting when set, else that.
    readonly property int defaultCursorSize: parseInt(Quickshell.env("HYPRCURSOR_SIZE")) || parseInt(Quickshell.env("XCURSOR_SIZE")) || 24
    readonly property int cursorSize: Settings.cursorSize > 0 ? Settings.cursorSize : defaultCursorSize

    // The user's cursor theme is what Hyprland started with.
    function now(gtkCursor: string): var {
        return {
            wallpaper: Wallpaper.current,
            gtkCursor: gtkCursor,
            home: Quickshell.env("HOME"),
            userCursor: {
                theme: Quickshell.env("HYPRCURSOR_THEME") || Quickshell.env("XCURSOR_THEME") || "Adwaita",
                size: cursorSize
            }
        };
    }

    // A new size goes on at once, for Hyprland and (gsettings) GTK apps.
    onCursorSizeChanged: {
        if (!started)
            return;
        run(L.reapply(defs(), Mode.current, now("")));
        exec(["gsettings", "set", "org.gnome.desktop.interface", "cursor-size", String(cursorSize)]);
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
            else if (a[0] === "wallpaper" && a.length > 2)
                setOrFallback(a[1], a[2]);
            else if (a[0] === "wallpaper")
                Wallpaper.set(a[1], "");
            else if (a[0] === "hyprCursor")
                exec(["hyprctl", "setcursor", a[1], String(a[2])]);
            else if (a[0] === "gtkCursor")
                exec(["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", a[1]]);
        }
    }

    // A mode's wallpaper, or (deleted since) a random one from its folder.
    function setOrFallback(path: string, folder: string) {
        fallback.path = path;
        fallback.mode = Mode.current;
        fallback.command = ["sh", "-c", '[ -f "$1" ] && exit 0; find "$(readlink -f "$2")" -maxdepth 1 -type f -print0; exit 3', "sh", path, folder];
        fallback.running = true;
    }

    Process {
        id: fallback
        property string path: ""
        property string mode: ""
        stdout: StdioCollector {
            id: fallbackOut
        }
        onExited: code => {
            const pick = code === 0 ? path : L.fallbackWallpaper(fallbackOut.text.split("\0"), Math.random());
            // Left the mode meanwhile: its wallpaper no longer belongs.
            if (Mode.current !== mode)
                return;
            if (pick === "")
                console.warn("ModeLook: no wallpaper in the mode's folder; keeping the current one");
            else
                Wallpaper.set(pick, "");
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
