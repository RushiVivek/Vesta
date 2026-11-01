import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// Overview (focus view, grid view) and Alt+Tab: commands for keybinds:
//   qs -c vesta ipc call overview focus
//   qs -c vesta ipc call overview grid
//   qs -c vesta ipc call overview alttab
//   qs -c vesta ipc call overview alttabBack
Scope {
    // Singletons start on first use: keep the window list and its order
    // current from the start.
    readonly property var windows: Windows
    readonly property var panel: OverviewPanel

    FocusView {}
    OverviewGrid {}

    IpcHandler {
        target: "overview"

        function focus(): void {
            OverviewPanel.toggle("focus");
        }

        function grid(): void {
            OverviewPanel.toggle("grid");
        }

        // The Alt+Tab switcher arrives with its window.
        function alttab(): void {
            console.log("Overview: alttab");
        }

        function alttabBack(): void {
            console.log("Overview: alttabBack");
        }
    }
}
