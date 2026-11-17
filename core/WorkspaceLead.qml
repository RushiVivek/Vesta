pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "lib/lead.js" as L

// Leads workspace switches for a mode with ModeDef.workspaceSwitch.
//
// While such a mode is on, core/lead.lua has rerouted the user's workspace
// binds to `qs ... ipc call workspace go <kind> <target>` (core/Ipc.qml).
// A press lands in go(): the mode's overlay winds up on the focused monitor
// (leadStarted), and when it fires, the switch is dispatched. Switches
// Vesta didn't start (scroll, swipe, the overview, other tools) are seen
// in Hyprland's events and shown as a follow.
Singleton {
    id: root

    // { overlay, curve, ms }, or null.
    readonly property var spec: Mode.resolved("workspaceSwitch")
    readonly property bool animated: !!spec && !Settings.reduceMotion

    signal leadStarted(string monitor, int dir)
    signal followed(string monitor, int dir)

    // The switch winding up: { lua, monitor }.
    property var pending: null
    // Which monitor Hyprland's workspace events are about, and each
    // monitor's workspace before the latest event.
    property string focused: Hyprland.focusedMonitor?.name ?? ""
    property var lastActive: ({})
    // monitor -> when we dispatched a lead there: its workspace event is
    // ours, already animated, not a follow.
    property var dispatched: ({})
    // A move-and-follow press: the window going along (Hyprland's address
    // form, as on its toplevels) and when, so an overlay can draw it being
    // carried. "" for a plain switch.
    property string carry: ""
    property real carryAt: 0

    // When the last switch went out, to tell a held or mashed key.
    property real lastSent: 0

    function go(kind: string, target: string) {
        const lua = L.dispatchLua(kind, target);
        if (lua === "") {
            console.warn("WorkspaceLead: unknown kind", kind);
            return;
        }
        carry = kind === "move" ? (Hyprland.activeToplevel?.address ?? "") : "";
        carryAt = Date.now();
        const mon = Hyprland.focusedMonitor;
        const name = mon?.name ?? "";
        const here = mon?.activeWorkspace?.id ?? 0;
        const all = Hyprland.workspaces.values.filter(ws => ws.id > 0);
        const ids = all.filter(ws => ws.monitor?.name === name).map(ws => ws.id).sort((a, b) => a - b);
        const elsewhere = all.filter(ws => ws.monitor?.name !== name).map(ws => ws.id);
        const dir = L.direction(here, L.targetId(target, here, ids, elsewhere));
        const slideMs = (spec?.ms ?? 500) / Math.max(0.5, Math.min(2, Settings.motionSpeed));
        const recent = Date.now() - lastSent < slideMs;
        const plan = L.goPlan({ animated: animated, pending: pending !== null, dir: dir, recent: recent });
        if (plan === "flush")
            fire();
        if (plan !== "lead") {
            lastSent = Date.now();
            Hypr.dispatch(lua);
            return;
        }
        pending = { lua: lua, monitor: name };
        safety.restart();
        leadStarted(name, dir);
    }

    // The overlay's windup is done (or it never said so in time).
    function fire() {
        const p = pending;
        if (p === null)
            return;
        pending = null;
        safety.stop();
        dispatched[p.monitor] = Date.now();
        lastSent = Date.now();
        Hypr.dispatch(p.lua);
    }

    // A view that animates a switch itself (Spider-Man's skyline overview,
    // swinging to the building it lands on) claims the switch it's about
    // to ask for, so its workspace event isn't shown again as a follow.
    function claim(monitor: string) {
        dispatched[monitor] = Date.now();
    }

    // A broken or unloaded overlay must not eat the key.
    Timer {
        id: safety
        interval: 1000
        onTriggered: root.fire()
    }

    // Leaving the mode (or turning on Reduce motion) mid-windup.
    onAnimatedChanged: if (!animated)
        fire()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "focusedmonv2") {
                const parts = event.data.split(",");
                root.focused = parts[0];
                const id = parseInt(parts[1]);
                if (id > 0 && !(parts[0] in root.lastActive))
                    root.lastActive[parts[0]] = id;
            } else if (event.name === "monitoraddedv2") {
                root.seed();
            } else if (event.name === "workspacev2") {
                const id = parseInt(event.data.split(",")[0]);
                const mon = root.focused;
                const dir = L.followDir(root.lastActive, mon, id);
                if (id > 0)
                    root.lastActive[mon] = id;
                const ours = root.dispatched[mon];
                if (ours !== undefined && Date.now() - ours < 1000) {
                    delete root.dispatched[mon];
                    return;
                }
                if (dir !== 0 && root.animated)
                    root.followed(mon, dir);
            }
        }
    }

    // Each monitor's workspace as a starting point, asked of Hyprland itself:
    // Quickshell's own monitor objects may not be read yet at startup, and
    // inside an event they already show the new workspace.
    function seed() {
        Hypr.run(["hyprctl", "-j", "monitors"], text => {
            let list = [];
            try {
                list = JSON.parse(text ?? "[]");
            } catch (e) {
                return;
            }
            for (const m of list)
                if (!(m.name in root.lastActive) && (m.activeWorkspace?.id ?? 0) > 0)
                    root.lastActive[m.name] = m.activeWorkspace.id;
        });
    }
    Component.onCompleted: seed()
}
