import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Special workspaces: background apps kept in their own special workspace,
// minimised and the scratchpad, each on a key (see docs/components/specials.md).
Scope {
    Component.onCompleted: Specials.keeping = true

    AppMenu {
        id: appMenu
    }

    IpcHandler {
        target: "specials"

        // Opens / closes the background-apps menu.
        function menu(): void {
            appMenu.toggle();
        }

        // Shows / hides the scratchpad.
        function scratchpad(): void {
            Specials.toggle("scratchpad");
        }

        // Minimises the focused window, or puts it back from minimised.
        function minimise(): void {
            Specials.hideOrRestore();
        }

        // Shows / hides the minimised windows.
        function minimized(): void {
            Specials.toggle("minimized");
        }
    }
}
