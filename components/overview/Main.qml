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
    // Undoes what a shell that stopped mid-view left behind.
    readonly property var liveHidden: LiveHidden

    FocusView {}
    OverviewGrid {}
    AltTab {
        id: altTab
    }

    // While a view or the Alt+Tab popup shows, this monitor's windows that
    // aren't on screen keep drawing, so their pictures move (LiveHidden).
    // All of them are handed over: besides hidden workspaces, monocle hides
    // windows and scrolling puts columns off screen on the one showing, and
    // Hyprland skips the ones it draws anyway. Followed while open: a window
    // opened or moved here joins.
    readonly property string liveMonitor: OverviewPanel.view === "focus" || OverviewPanel.view === "grid" ? OverviewPanel.monitor : altTab.showing ? altTab.monitor : ""
    readonly property var hidden: liveMonitor !== "" ? Windows.on(liveMonitor) : []
    onHiddenChanged: hidden.length > 0 ? LiveHidden.hold(hidden) : null
    onLiveMonitorChanged: {
        if (liveMonitor === "")
            LiveHidden.release();
    }

    IpcHandler {
        target: "overview"

        function focus(): void {
            OverviewPanel.toggle("focus");
        }

        function grid(): void {
            OverviewPanel.toggle("grid");
        }

        // Alt+Tab: opens the switcher, or moves the pick while it's open.
        function alttab(): void {
            altTab.next();
        }

        function alttabBack(): void {
            altTab.back();
        }
    }
}
