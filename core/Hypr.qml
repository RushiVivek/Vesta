pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "lib/modes.js" as M

// Talks to Hyprland, and keeps it in step with the active mode.
//
// The shell never edits ~/.config/hypr. A mode's Lua is applied on top of
// the user's config with `hyprctl eval`; going back means `hyprctl reload`,
// which re-reads the user's files. Hyprland forgets eval'd settings on every
// reload, so the current mode is re-applied whenever one happens.
Singleton {
    id: root

    // One Hyprland dispatch, as a Lua expression (Hyprland runs the Lua
    // config), e.g. hl.dsp.focus({ workspace = 3 }).
    function dispatch(lua: string) {
        Hyprland.dispatch(lua);
    }

    function evalLua(lua: string) {
        run(["hyprctl", "eval", lua]);
    }

    function reload() {
        run(["hyprctl", "reload"]);
    }

    // Always applied, under every mode: Vesta's own popups and panels move
    // the way the mode says, so Hyprland must not animate them as well
    // (its layer slide/fade ran on top of ours and made them stutter).
    readonly property string ownLayersLua: 'hl.layer_rule({ match = { namespace = "^(vesta-.*)$" }, no_anim = true })'

    function luaOf(mode: string): string {
        const lua = Mode.defs[mode]?.hyprLua ?? "";
        return lua !== "" ? ownLayersLua + "\n" + lua : ownLayersLua;
    }

    function apply(actions) {
        for (const action of actions) {
            if (action[0] === "eval") {
                evalLua(action[1]);
                remember(action[1]);
            } else {
                reload();
                remember("");
            }
        }
    }

    // The Lua Hyprland currently holds from us, kept on disk: if the shell
    // stops (crash, restart) while a themed mode is applied, the next start
    // knows to reload it away even if the mode is gone.
    function remember(lua: string) {
        if (lua !== lastApplied.text())
            lastApplied.setText(lua);
    }

    FileView {
        id: lastApplied
        path: Paths.cacheDir + "/applied.lua"
        // Read before the startup apply below.
        blockLoading: true
        printErrors: false
    }

    // "" means the mode doesn't care, so whatever theme is set stays.
    function applyLockTheme(mode: string) {
        const theme = Mode.defs[mode]?.lockTheme ?? "";
        if (theme !== "")
            run(["darwan", "set", "lock.theme", theme]);
    }

    // Startup isn't a switch, but Hyprland may still hold Lua from before
    // the shell last stopped; hyprActions decides whether to reload it away.
    function applyCurrent() {
        apply(M.hyprActions(lastApplied.text(), luaOf(Mode.current), "startup"));
        applyLockTheme(Mode.current);
    }

    Connections {
        target: Mode
        function onSwitched(prev, next) {
            root.apply(M.hyprActions(root.luaOf(prev), root.luaOf(next), "switch"));
            root.applyLockTheme(next);
        }
        function onReadyChanged() {
            if (Mode.ready)
                root.applyCurrent();
        }
    }

    // Changing Normal's lock theme while in Normal applies it right away.
    Connections {
        target: Settings
        function onNormalLockThemeChanged() {
            if (Mode.ready && Mode.current === "normal")
                root.applyLockTheme("normal");
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.apply(M.hyprActions(root.luaOf(Mode.current), root.luaOf(Mode.current), "configreloaded"));
        }
    }

    Component.onCompleted: {
        if (Mode.ready)
            applyCurrent();
    }

    // Commands run in the background, one at a time and in order: a quick
    // switch there and back must not let an eval land after the reload that
    // was meant to undo it. Failures are logged, never fatal (e.g. Darwan
    // not installed).
    property var queue: []

    function run(command) {
        queue.push(command);
        if (!proc.running)
            next();
    }

    function next() {
        if (queue.length === 0)
            return;
        proc.command = queue.shift();
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => {
            // hyprctl can exit 0 when a command fails; only an "ok" reply means success.
            const reply = out.text.trim();
            if (code !== 0 || (reply !== "" && reply !== "ok"))
                console.warn(proc.command.join(" "), "failed:", code, reply, err.text.trim());
            root.next();
        }
    }
}
