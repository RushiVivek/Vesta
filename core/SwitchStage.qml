import QtQuick
import Quickshell
import Quickshell.Wayland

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
                screen: loader.modelData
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
                        overlay.item.lead(dir);
                    }
                    function onFollowed(monitor, dir) {
                        if (monitor !== loader.modelData.name || !overlay.item)
                            return;
                        figureSource.refresh();
                        overlay.item.follow(dir);
                    }
                }
            }
        }
    }
}
