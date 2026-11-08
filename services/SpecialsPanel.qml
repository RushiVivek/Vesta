pragma Singleton

import QtQuick
import Quickshell
import qs.core

// Whether the background-apps menu or the layout picker is open. Lives in
// services so the other panels can close them (LauncherPanel.closeOthers)
// and they can close the other panels; both take the keyboard.
Singleton {
    id: root

    property bool menu: false
    property bool picker: false
    property real closedAt: 0

    readonly property bool open: menu || picker

    // Opens `which` ("menu" or "picker") after closing every other Vesta
    // panel that takes the keyboard (the launcher too). True if one was on
    // screen: then the caller waits LauncherPanel.settleMs before taking the
    // keyboard, or Hyprland hands it back to the window underneath as that
    // panel goes.
    function claim(which: string): bool {
        const launcherOpen = LauncherPanel.view !== "";
        LauncherPanel.close();
        // Closes the other of menu/picker too (it counts as a panel there).
        const wait = LauncherPanel.closeOthers();
        menu = which === "menu";
        picker = which === "picker";
        return wait || launcherOpen || Date.now() - LauncherPanel.closedAt < LauncherPanel.settleMs;
    }

    function close() {
        if (!open)
            return;
        menu = false;
        picker = false;
        closedAt = Date.now();
    }
}
