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

                Loader {
                    id: overlay
                    anchors.fill: parent
                    sourceComponent: WorkspaceLead.spec?.overlay ?? null
                    onLoaded: {
                        item.curve = Qt.binding(() => WorkspaceLead.spec?.curve ?? item.curve);
                        item.ms = Qt.binding(() => WorkspaceLead.spec?.ms ?? item.ms);
                        item.speed = Qt.binding(() => Math.max(0.5, Math.min(2, Settings.motionSpeed)));
                        item.fired.connect(WorkspaceLead.fire);
                    }
                }

                Connections {
                    target: WorkspaceLead
                    function onLeadStarted(monitor, dir) {
                        if (monitor === loader.modelData.name && overlay.item)
                            overlay.item.lead(dir);
                    }
                    function onFollowed(monitor, dir) {
                        if (monitor === loader.modelData.name && overlay.item)
                            overlay.item.follow(dir);
                    }
                }
            }
        }
    }
}
