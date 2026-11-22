pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "lib/modes.js" as M
import "lib/overrides.js" as O
import "lib/lead.js" as L
import "lib/windowframe.js" as WF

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
        const def = Mode.defs[mode];
        const parts = [ownLayersLua];
        if ((def?.hyprLua ?? "") !== "")
            parts.push(def.hyprLua);
        // The window frame picked for the mode, if any (and if the plugin
        // is loaded; the Lua checks).
        const frame = WF.lua(WF.chosen(def?.windowFrames ?? [], Settings.modeFrames?.[mode]));
        if (frame !== "")
            parts.push(frame);
        // A mode that leads workspace switches: Hyprland's slide on its
        // curve, and the user's workspace binds rerouted through the shell
        // (core/lead.lua). The reload that leaves the mode undoes both.
        const ws = def?.workspaceSwitch;
        if (ws)
            parts.push(L.leadLua({
                curve: ws.curve,
                ms: ws.ms,
                speed: Settings.motionSpeed,
                script: Paths.shellDir + "/core/lead.lua",
                call: "qs -p '" + Paths.shellDir.replace(/'/g, "'\\''") + "' ipc call workspace go"
            }));
        return parts.join("\n");
    }

    // Hyprland's slide follows the Motion speed setting. A slider sends many
    // changes, so the Lua is re-applied once it settles.
    Connections {
        target: Settings
        function onMotionSpeedChanged() {
            if (Mode.ready && Mode.def?.workspaceSwitch)
                speedSettle.restart();
        }
        // A new frame goes on at once. Only a mode with frames re-applies:
        // anywhere else nothing changes, and re-applying means a reload.
        function onModeFramesChanged() {
            if (Mode.ready && (Mode.def?.windowFrames ?? []).length > 0)
                root.apply(M.hyprActions(lastApplied.text(), root.luaOf(Mode.current), "switch"));
        }
    }
    Timer {
        id: speedSettle
        interval: 600
        onTriggered: root.apply(M.hyprActions(lastApplied.text(), root.luaOf(Mode.current), "switch"))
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

    // A lockTheme of "" means the mode doesn't care, so whatever theme is
    // set stays. Then the mode's lockSettings (e.g. Spider-Man's suit).
    function applyLockTheme(mode: string) {
        for (const command of M.lockCommands(Mode.defs[mode]))
            run(command);
    }

    // Startup isn't a switch, but Hyprland may still hold Lua from before
    // the shell last stopped; hyprActions decides whether to reload it away.
    function applyCurrent() {
        apply(M.hyprActions(lastApplied.text(), luaOf(Mode.current), "startup"));
        applyLockTheme(Mode.current);
        startOverrides();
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

    // The current mode's lock settings changing (Spider-Man's suit following
    // the skin picked in Settings → Look) applies them right away.
    Connections {
        target: Mode.def
        function onLockSettingsChanged() {
            if (Mode.ready)
                root.applyLockTheme(Mode.current);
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
            if (event.name === "configreloaded") {
                // The read is queued before the mode's Lua, so it sees the
                // config's own values; the overrides go back on after both.
                if (root.started)
                    root.check(false, null);
                root.apply(M.hyprActions(root.luaOf(Mode.current), root.luaOf(Mode.current), "configreloaded"));
            } else if (event.name === "monitoraddedv2" && root.started) {
                // Every monitor override, not just the new monitor's: one the
                // blackout guard held back (a laptop screen kept on while
                // undocked) can go back on now there is another screen.
                root.check(true, null);
            }
        }
    }

    Component.onCompleted: {
        if (Mode.ready)
            applyCurrent();
    }

    // Overrides: Hyprland options the Settings window changed, kept in
    // Settings.hyprOverrides as { key: { value, base } } (core/lib/overrides.js).
    // The last change wins, from either side, per setting: a reload that
    // reset one puts it back, a config edit that changed it drops it.

    // Emitted after every check, once the overrides it re-applies are queued:
    // a read queued from here sees the final values.
    signal overridesChecked

    // Option keys look like "input:touchpad:natural_scroll"; `live` is the
    // value Hyprland has now, kept as the base by the first change.
    function setOption(key: string, value: var, live: var) {
        if (!O.validOptionKey(key) || !O.validOptionValue(value)) {
            console.warn("Hypr: refusing option", key, JSON.stringify(value));
            return;
        }
        writeOverrides(O.record(Settings.hyprOverrides ?? {}, key, value, live));
        evalLua(O.optionLua(key, value));
    }

    // A monitor, by description: { mode, position, scale, enabled }.
    function setMonitor(description: string, value: var, live: var) {
        writeOverrides(O.record(Settings.hyprOverrides ?? {}, "monitor:" + description, value, live));
        evalLua(O.monitorLua(description, value));
    }

    // "Reset to Hyprland config": forget the overrides under `prefix`
    // ("input:", "monitor:") and reload the config; the others go back on.
    function resetOverrides(prefix: string) {
        const all = Settings.hyprOverrides ?? {};
        const next = {};
        for (const k of Object.keys(all))
            if (!k.startsWith(prefix))
                next[k] = all[k];
        writeOverrides(next);
        reload();
    }

    // Reads options in queue order: done({ key: value }), undefined for a
    // value that couldn't be read.
    function readOptions(keys: var, done: var) {
        run(["hyprctl", "-j", "--batch", O.readBatch(keys, false)], text => {
            const replies = text === null ? null : O.batchReplies(text, keys.length);
            const out = {};
            keys.forEach((k, i) => out[k] = replies ? O.optionValue(replies[i]) : undefined);
            done(out);
        });
    }

    // What the overrides were when last seen, to tell Vesta's own writes from
    // a hand edit of settings.json.
    property var known: ({})
    property bool started: false
    property var warned: ({})

    function writeOverrides(next) {
        known = next;
        Settings.hyprOverrides = next;
    }

    // Startup: Hyprland may have reloaded while the shell was off. A monitor
    // change still on trial when the shell stopped is undone by the first
    // check, once it has read the monitors (so the undo can't turn off the
    // last screen that's on either), and that monitor's override sits the
    // check out: the read shows the state from before the undo.
    function startOverrides() {
        known = Settings.hyprOverrides ?? {};
        started = true;
        const p = O.parseHeld(heldFile.text());
        if (p !== null) {
            recovery = p;
            recovering = "monitor:" + p.description;
        }
        if (heldFile.text() !== "")
            heldFile.setText("");
        check(false, null);
    }

    // `monitors` is null when they couldn't be read: then only an undo that
    // turns a monitor on is safe.
    function undoHeld(monitors, turnedOff) {
        const p = recovery;
        recovery = null;
        if (p === null)
            return;
        const off = p.previous.enabled === false;
        if (off && (monitors === null || O.wouldBlackout(monitors, p.description, p.previous, turnedOff))) {
            console.warn("Hypr: not undoing the unconfirmed display change on", p.description + ": it would turn off the last screen");
            return;
        }
        console.warn("Hypr: undoing a display change left unconfirmed when the shell stopped");
        if (off)
            turnedOff.push(p.description);
        evalLua(O.monitorLua(p.description, p.previous));
    }

    // A monitor change on trial (the Displays page's countdown): checks leave
    // that monitor alone until it's released, and the state to go back to is
    // kept on disk in case the shell stops before then.
    property string held: ""
    property string recovering: ""
    // The held change to undo at startup ({ description, previous }).
    property var recovery: null

    function holdMonitor(description: string, previous: var) {
        held = "monitor:" + description;
        heldFile.setText(JSON.stringify({ description: description, previous: previous }));
    }

    function releaseMonitor() {
        held = "";
        if (heldFile.text() !== "")
            heldFile.setText("");
    }

    FileView {
        id: heldFile
        path: Paths.cacheDir + "/display-pending.json"
        // Read before the startup check.
        blockLoading: true
        printErrors: false
    }

    // A hand edit applies live. A removed override needs the config's value
    // back, which a reload gives (and its check re-applies the rest).
    Connections {
        target: Settings
        function onHyprOverridesChanged() {
            const now = Settings.hyprOverrides ?? {};
            if (!root.started || O.same(now, root.known))
                return;
            const prev = root.known;
            root.known = now;
            if (Object.keys(prev).some(k => !(k in now)))
                root.reload();
            else
                root.check(false, prev);
        }
    }

    // One read of every override and of the monitors, then keep / re-apply /
    // drop each. `plugged`: a monitor just appeared, so only the monitor
    // overrides are checked, and only re-applied (O.toCheck). `prev`: the
    // overrides before a hand edit.
    function check(plugged, prev) {
        const snapshot = O.toCheck(Settings.hyprOverrides, plugged);
        const keys = Object.keys(snapshot).filter(k => !k.startsWith("monitor:") && O.validOptionKey(k));
        run(["hyprctl", "-j", "--batch", O.readBatch(keys, true)], text => settle(snapshot, keys, plugged, prev, text));
    }

    function settle(snapshot, keys, plugged, prev, text) {
        // text is null when the read failed.
        const replies = text === null ? null : O.batchReplies(text, keys.length + 1);
        if (replies === null) {
            console.warn("Hypr: couldn't read the overrides:", String(text).trim());
            undoHeld(null, []);
            recovering = "";
            overridesChecked();
            return;
        }
        const monitors = Array.isArray(replies[keys.length]) ? replies[keys.length] : [];
        const next = Object.assign({}, Settings.hyprOverrides ?? {});
        let changed = false;
        // Monitors this check turns off, for the blackout guard below.
        const turnedOff = [];
        undoHeld(monitors, turnedOff);
        for (const key of Object.keys(snapshot)) {
            const o = snapshot[key];
            // Changed in Settings since the read was queued: that change wins.
            if (!O.same(next[key], o))
                continue;
            const monitor = key.startsWith("monitor:");
            let live;
            if (monitor && !O.validMonitorValue(o?.value)) {
                // A hand edit that isn't a whole monitor state (no boolean
                // `enabled`, say) would turn the monitor off or worse.
                console.warn("Hypr: dropping a monitor override that isn't { mode, position, scale, enabled }:", key);
                delete next[key];
                changed = true;
                continue;
            } else if (monitor) {
                // Being tried by the Displays page (or was, when the shell
                // stopped mid-countdown): its Keep or Revert decides.
                if (key === held || key === recovering)
                    continue;
                const m = monitors.find(x => x.description === key.slice(8));
                // Not connected: kept for when it is.
                if (!m)
                    continue;
                live = O.monitorState(m);
            } else if (O.validOptionKey(key) && O.validOptionValue(o?.value)) {
                live = O.optionValue(replies[keys.indexOf(key)]);
                // A reply we don't understand decides nothing.
                if (live === undefined) {
                    warnOnce(key, "Hypr: couldn't read option " + key + "; its override is left alone");
                    continue;
                }
            } else {
                console.warn("Hypr: dropping override with a bad key or value:", key);
                delete next[key];
                changed = true;
                continue;
            }
            const d = plugged && monitor ? O.decideMonitor(o, live, true) : O.decideEdited(o, prev ? prev[key] : undefined, live, monitor);
            if (d === "reapply" && monitor && O.wouldBlackout(monitors, key.slice(8), o.value, turnedOff)) {
                // Turning off the only screen that's on would leave nothing to see.
                warnOnce(key + ":blackout", "Hypr: not turning off " + key.slice(8) + ", no other monitor is on; the override stays saved");
            } else if (d === "reapply") {
                if (monitor && o.value.enabled === false)
                    turnedOff.push(key.slice(8));
                evalLua(monitor ? O.monitorLua(key.slice(8), o.value) : O.optionLua(key, o.value));
            } else if (d === "drop") {
                delete next[key];
                changed = true;
            }
        }
        if (changed)
            writeOverrides(next);
        recovering = "";
        overridesChecked();
    }

    function warnOnce(key, message) {
        if (warned[key])
            return;
        warned[key] = true;
        console.warn(message);
    }

    // Commands run in the background, one at a time and in order: a quick
    // switch there and back must not let an eval land after the reload that
    // was meant to undo it. Failures are logged, never fatal (e.g. Darwan
    // not installed). An entry is { command, done }: done(stdout) is called
    // with the reply, for reads, or done(null) if the command failed.
    property var queue: []
    property var current: null

    function run(command, done) {
        queue.push({ command: command, done: done ?? null, finished: false });
        if (current === null)
            next();
    }

    function next() {
        current = queue.length > 0 ? queue.shift() : null;
        if (current === null)
            return;
        proc.command = current.command;
        proc.running = true;
    }

    // code is null when the command couldn't start at all.
    function finish(entry, code) {
        entry.finished = true;
        const reply = code === null ? "" : out.text.trim();
        const failed = code !== 0 || (!entry.done && reply !== "" && reply !== "ok");
        // hyprctl can exit 0 when a command fails; only an "ok" reply means success.
        if (failed)
            console.warn(entry.command.join(" "), code === null ? "couldn't start" : "failed: " + code, reply, code === null ? "" : err.text.trim());
        try {
            if (entry.done)
                entry.done(code === 0 ? out.text : null);
        } catch (e) {
            console.warn("Hypr:", e);
        }
        next();
    }

    Process {
        id: proc
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => root.finish(root.current, code)
        // A command that can't start (binary missing) stops running without
        // an exit; without this the queue would wait for it forever. Checked
        // a moment later, in case the exit is still on its way.
        onRunningChanged: {
            const entry = root.current;
            if (!running && entry !== null)
                Qt.callLater(() => {
                    if (root.current === entry && !entry.finished && !proc.running)
                        root.finish(entry, null);
                });
        }
    }
}
