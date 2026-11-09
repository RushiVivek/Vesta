import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Where a mode's workspace-switch overlay (ModeDef.workspaceSwitch) is
// drawn: one click-through, full-screen layer per monitor, there only while
// the mode leads switches and mapped only while the overlay draws, so it
// costs nothing (a fullscreen game keeps direct scanout) in between.
Scope {
    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: loader
            required property var modelData
            active: WorkspaceLead.animated

            PanelWindow {
                id: win
                screen: loader.modelData

                // The window a move-and-follow press is taking along (see
                // WorkspaceLead.carry), handed to overlays that draw it
                // (SpriteSwitch.carryRect); only for a press just made.
                property string carry: ""
                property int leftWs: 0

                function carryFrom() {
                    const fresh = Date.now() - WorkspaceLead.carryAt < 1500;
                    carry = fresh ? WorkspaceLead.carry : "";
                    leftWs = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0;
                    if (overlay.item && "carryRect" in overlay.item)
                        overlay.item.carryRect = carry !== "" ? carryRect : null;
                }

                // Its rect on this monitor, in its workspace; null once gone.
                function carryRect() {
                    const t = Hyprland.toplevels.values.find(x => x.address === win.carry);
                    const o = t?.lastIpcObject;
                    if (!o || !o.at || !o.size)
                        return null;
                    const ws = t.workspace?.id ?? o.workspace?.id ?? 0;
                    // Hyprland's layout position of this monitor (a display
                    // override can put it where Qt's screen isn't).
                    const m = Hyprland.monitors.values.find(x => x.name === loader.modelData.name)?.lastIpcObject ?? {};
                    return { x: o.at[0] - (m.x ?? 0), y: o.at[1] - (m.y ?? 0), w: o.size[0], h: o.size[1], old: ws === win.leftWs };
                }

                // Where it is changes as Hyprland moves it: asked again while
                // it's drawn.
                Timer {
                    interval: 100
                    repeat: true
                    running: win.carry !== "" && (overlay.item?.busy ?? false)
                    onTriggered: Hyprland.refreshToplevels()
                }
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "vesta-switch"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {}
                visible: overlay.item?.busy ?? false

                // The mode's built figures, for sprite overlays (SpriteSwitch).
                SpriteSource {
                    id: figureSource
                    figures: WorkspaceLead.spec?.figures ?? ""
                }

                Loader {
                    id: overlay
                    anchors.fill: parent
                    sourceComponent: WorkspaceLead.spec?.overlay ?? null
                    onLoaded: item.fired.connect(WorkspaceLead.fire)
                }
                // Only while both exist: the overlay goes when the mode does.
                Binding {
                    when: overlay.item !== null && !!WorkspaceLead.spec
                    target: overlay.item
                    property: "curve"
                    value: WorkspaceLead.spec?.curve
                }
                Binding {
                    when: overlay.item !== null && !!WorkspaceLead.spec
                    target: overlay.item
                    property: "ms"
                    value: WorkspaceLead.spec?.ms ?? 500
                }
                Binding {
                    when: overlay.item !== null && "packMeta" in overlay.item
                    target: overlay.item
                    property: "packMeta"
                    value: figureSource.meta
                }
                Binding {
                    when: overlay.item !== null && "packDir" in overlay.item
                    target: overlay.item
                    property: "packDir"
                    value: figureSource.dir
                }
                Binding {
                    when: overlay.item !== null
                    target: overlay.item
                    property: "speed"
                    value: Math.max(0.5, Math.min(2, Settings.motionSpeed))
                }

                Connections {
                    target: WorkspaceLead
                    function onLeadStarted(monitor, dir) {
                        if (monitor !== loader.modelData.name || !overlay.item)
                            return;
                        // Picks up figures built while the shell runs.
                        figureSource.refresh();
                        win.carryFrom();
                        overlay.item.lead(dir);
                    }
                    function onFollowed(monitor, dir) {
                        if (monitor !== loader.modelData.name || !overlay.item)
                            return;
                        figureSource.refresh();
                        win.carryFrom();
                        overlay.item.follow(dir);
                    }
                }
            }
        }
    }
}
