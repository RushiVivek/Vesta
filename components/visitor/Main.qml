import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import "lib/visit.js" as V

// Visits: once a minute, with chance Settings.visitChance, the mode's
// figure drops in on the focused monitor for a few seconds (the moves are
// the mode's ModeDef.visitor). One click-through window per screen, there
// only while the mode has a visitor and mapped only while he's drawn.
// Rules: lib/visit.js; docs/components/visitor.md.
//
//   qs -c vesta ipc call visitor visit    (a visit now: everything but the dice)
Scope {
    id: root

    readonly property var moves: Mode.resolved("visitor")
    // The screen a visit is playing on, "" when none is.
    property string playing: ""
    // When the last workspace switch started (ms since the epoch).
    property real switchAt: 0

    // A visit on screen `name`, the web at `frac` of its width.
    signal requested(string name, real frac)
    // A workspace switch: whoever is visiting leaves.
    signal leaving()

    function tryVisit(force: bool): bool {
        const chance = V.chanceOf(Settings.visitChance);
        const ok = V.canVisit({
            hasVisitor: Array.isArray(moves) ? moves.length > 0 : !!moves,
            hasHang: (Figures.meta?.roles?.hang?.length ?? 0) > 0,
            reduceMotion: Settings.reduceMotion,
            chance: chance,
            busy: playing !== "",
            idle: idle.isIdle,
            fullscreen: Hyprland.focusedMonitor?.activeWorkspace?.hasFullscreen ?? false,
            switching: Date.now() - switchAt < 1500
        });
        if (!ok || (!force && Math.random() >= chance))
            return false;
        const name = V.screenFor(Quickshell.screens.map(s => s.name), Hyprland.focusedMonitor?.name ?? "");
        if (name === "")
            return false;
        // Picks up figures rebuilt while the shell runs.
        Figures.refresh();
        requested(name, 0.1 + 0.8 * Math.random());
        return playing !== "";
    }

    Timer {
        interval: 60000
        repeat: true
        running: !!root.moves
        onTriggered: root.tryVisit(false)
    }

    // No input for a minute: away, screensaver or locked. No rolls then.
    IdleMonitor {
        id: idle
        enabled: !!root.moves
        timeout: 60
        respectInhibitors: false
    }

    Connections {
        target: WorkspaceLead
        function onLeadStarted(monitor, dir) {
            root.switchAt = Date.now();
            root.leaving();
        }
        function onFollowed(monitor, dir) {
            root.switchAt = Date.now();
            root.leaving();
        }
    }

    IpcHandler {
        target: "visitor"

        function visit(): void {
            root.tryVisit(true);
        }
    }

    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: loader
            required property var modelData
            active: !!root.moves

            PanelWindow {
                screen: loader.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "vesta-visitor"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {}
                visible: visitor.busy

                Visitor {
                    id: visitor
                    // The screen's size: known before the window is first mapped.
                    width: loader.modelData.width
                    height: loader.modelData.height
                    moveComponents: root.moves ?? []
                    packDir: Figures.dir
                    packMeta: Figures.meta
                    size: Math.max(1, Math.min(2, Number(Settings.switchSize) || 1))
                    speed: Math.max(0.5, Math.min(2, Settings.motionSpeed))
                    // Where the free screen starts: under the bar when it's at the top.
                    topInset: Registry.components.includes("bar") && Settings.barPosition !== "bottom" ? Theme.barHeight : 0

                    onBusyChanged: if (!busy && root.playing === loader.modelData.name) root.playing = ""
                    // Gone mid-visit (the mode or the screen went): no longer playing.
                    Component.onDestruction: if (root.playing === loader.modelData.name) root.playing = ""
                }

                Connections {
                    target: root
                    function onRequested(name, frac) {
                        if (name === loader.modelData.name && visitor.start(visitor.width * frac))
                            root.playing = name;
                    }
                    function onLeaving() {
                        visitor.leave();
                    }
                }
            }
        }
    }
}
