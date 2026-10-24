pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "../core/lib/overrides.js" as O
import "lib/displays.js" as D

// The monitors, read live from Hyprland, and changes to them. A change is
// tried at once but only saved (as a Hypr override) when the user keeps it:
// until then a 15 s countdown runs, and running out puts back exactly what
// was there before, so a mode that shows nothing can't strand anyone.
Singleton {
    id: root

    // One per monitor: { name, description, state, modes, x, y, w, h }.
    // state is overrides.monitorState ({ mode, position, scale, enabled });
    // modes are in the same form as state.mode; x, y, w, h are logical
    // pixels (w and h account for the scale).
    property var monitors: []

    // The change waiting for Keep: { description, value, previous }.
    property var pending: null
    readonly property bool confirming: pending !== null
    property int secondsLeft: 0
    // A change is being read or is landing; nothing else may start yet.
    property bool busy: false

    // Turning this monitor off would leave none on.
    function lastEnabled(description: string): bool {
        return !monitors.some(m => m.description !== description && m.state.enabled);
    }

    function setMode(description: string, mode: string) {
        change(description, { mode: mode });
    }
    function setScale(description: string, scale: real) {
        change(description, { scale: scale });
    }
    function setPosition(description: string, x: int, y: int) {
        change(description, { position: x + "x" + y });
    }
    function setEnabled(description: string, on: bool) {
        const m = monitors.find(x => x.description === description);
        if (!m)
            return;
        if (!on) {
            change(description, { enabled: false });
            return;
        }
        // A monitor that's off may report no mode or position worth reusing.
        const mode = D.normalMode(m.state.mode) !== null && !m.state.mode.startsWith("0x0") ? m.state.mode : (m.modes[0] ?? "preferred");
        const others = monitors.filter(x => x.description !== description && x.state.enabled);
        const at = D.rightOf(others);
        change(description, { enabled: true, mode: mode, position: at.x + "x" + at.y });
    }

    function change(description, fields) {
        const m = monitors.find(x => x.description === description);
        if (m)
            apply(description, Object.assign({}, m.state, fields));
    }

    // Tries `value` on the monitor and starts the countdown. Refused while a
    // change is waiting for Keep (the overlay covers the screens then, and a
    // second change would muddle what Revert goes back to), and when it
    // would turn off the last monitor that's on.
    function apply(description: string, value: var) {
        if (confirming || busy) {
            console.warn("Displays: another change is still waiting or landing");
            return;
        }
        if (!value.enabled && lastEnabled(description)) {
            console.warn("Displays: refusing to turn off the last monitor that's on");
            return;
        }
        busy = true;
        // The previous state is read now, in queue order, so Revert restores
        // what Hyprland really had.
        read(list => {
            busy = false;
            const m = list.find(x => x.description === description);
            if (!m)
                return;
            const previous = m.state;
            if (!value.enabled && !list.some(x => x.description !== description && x.state.enabled)) {
                console.warn("Displays: refusing to turn off the last monitor that's on");
                return;
            }
            if (O.same(value, previous))
                return;
            pending = { description: description, value: value, previous: previous };
            pendingFile.setText(JSON.stringify({ description: description, previous: previous }));
            secondsLeft = 15;
            countdown.restart();
            Hypr.evalLua(O.monitorLua(description, value));
            settle();
        });
    }

    // Saves the change as an override. What's recorded is what Hyprland
    // actually holds now if the change has landed (it may round a scale, or
    // move a monitor), else the value asked for.
    function keep() {
        if (!confirming)
            return;
        const p = pending;
        stop();
        busy = true;
        read(list => {
            const m = list.find(x => x.description === p.description);
            const landed = m && !O.same(m.state, p.previous);
            Hypr.setMonitor(p.description, landed ? m.state : p.value, p.previous);
            settle();
        });
    }

    // Puts back the state from before the change; nothing is saved.
    function revert() {
        if (!confirming)
            return;
        const p = pending;
        stop();
        busy = true;
        Hypr.evalLua(O.monitorLua(p.description, p.previous));
        settle();
    }

    // Hyprland applies a monitor change a moment after the eval returns, so
    // the re-read waits; until it's in, `busy` holds off the next change
    // (whose "previous" would otherwise be read too early).
    function settle() {
        busy = true;
        settleTimer.restart();
    }

    Timer {
        id: settleTimer
        interval: 1000
        onTriggered: root.read(list => {
            root.monitors = list;
            root.busy = false;
        })
    }

    // "Reset to Hyprland config": forgets every monitor override.
    function reset() {
        if (confirming || busy)
            return;
        Hypr.resetOverrides("monitor:");
    }

    function stop() {
        countdown.stop();
        pending = null;
        secondsLeft = 0;
        pendingFile.setText("");
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            root.secondsLeft -= 1;
            if (root.secondsLeft <= 0)
                root.revert();
        }
    }

    // Reads every monitor through Hypr's queue, so it sees whatever was
    // queued before it. done(list); not called if the read failed.
    function read(done) {
        Hypr.run(["hyprctl", "monitors", "all", "-j"], text => {
            let raw = null;
            try {
                raw = text === null ? null : JSON.parse(text);
            } catch (e) {}
            if (!Array.isArray(raw)) {
                console.warn("Displays: couldn't read the monitors");
                root.busy = false;
                return;
            }
            done(raw.map(root.entry));
        });
    }

    function entry(m) {
        const size = D.logicalSize(m.width, m.height, m.scale, m.transform);
        return {
            name: m.name,
            description: m.description,
            state: O.monitorState(m),
            modes: (m.availableModes ?? []).map(D.normalMode).filter(x => x !== null),
            x: m.x,
            y: m.y,
            w: size.w,
            h: size.h
        };
    }

    function refresh() {
        read(list => root.monitors = list);
    }

    // After every override check (startup, config reloads, a monitor plugged
    // in), once the overrides are back on, and on monitor events; each read
    // again a moment later, as a change may still be landing.
    Connections {
        target: Hypr
        function onOverridesChecked() {
            root.refresh();
            recheck.restart();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["monitoradded", "monitorremoved", "configreloaded"].includes(event.name)) {
                root.refresh();
                recheck.restart();
            }
        }
    }

    Timer {
        id: recheck
        interval: 1000
        onTriggered: root.refresh()
    }

    // A change still waiting when the shell stopped (a crash mid-countdown)
    // is undone on the next start.
    FileView {
        id: pendingFile
        path: Paths.cacheDir + "/display-pending.json"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        const text = pendingFile.text().trim();
        if (text !== "") {
            try {
                const p = JSON.parse(text);
                if (typeof p.description === "string" && p.previous && typeof p.previous === "object") {
                    console.warn("Displays: undoing a change left unconfirmed when the shell stopped");
                    Hypr.evalLua(O.monitorLua(p.description, p.previous));
                }
            } catch (e) {}
            pendingFile.setText("");
        }
        refresh();
    }
}
