import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Special workspaces: background apps kept in their own special workspace,
// minimised and the scratchpad, each on a key (see docs/components/specials.md).
Scope {
    Component.onCompleted: Specials.keeping = true
    // Puts picked layouts back after a reload, so it watches from the start.
    readonly property var layouts: WorkspaceLayouts

    AppMenu {
        id: appMenu
    }

    LayoutPicker {
        id: layoutPicker
    }

    IpcHandler {
        target: "specials"

        // Opens / closes the background-apps menu.
        function menu(): void {
            appMenu.menuKey();
        }

        // The layout picker: opens it, or steps on / back while it's open.
        function layouts(): void {
            layoutPicker.next();
        }

        function layoutsBack(): void {
            layoutPicker.back();
        }

        // Shows / hides the scratchpad.
        function scratchpad(): void {
            Specials.toggle("scratchpad");
        }

        // Minimises the focused window, or puts it back from minimised.
        function minimise(): void {
            Specials.sendOrRestore("minimized");
        }

        // Sends the focused window to the scratchpad, or puts it back from it.
        function toScratchpad(): void {
            Specials.sendOrRestore("scratchpad");
        }

        // Shows / hides the minimised windows.
        function minimized(): void {
            Specials.toggle("minimized");
        }
    }
}
