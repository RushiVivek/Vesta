pragma Singleton

import QtQuick
import Quickshell
import qs.core
import "lib/launcher.js" as L

// Whether the system monitor is open, and which page it shows ("apps" or
// "hardware"). Lives in services so quick settings and the launcher can open
// it; it starts nothing by itself.
//
// Like the launcher, it closes every other Vesta panel first and shows only
// once they've gone (`showing`): Hyprland hands the keyboard to the window
// underneath when a keyboard-holding layer unmaps under another one.
Singleton {
    id: root

    property bool open: false
    property string page: "apps"
    // Open, but waiting for another panel to finish going.
    property bool waiting: false
    readonly property bool showing: open && !waiting

    // Named `show` because a function can't share the `open` property's name.
    function show() {
        if (open)
            return;
        const launcherWasOpen = LauncherPanel.view !== "";
        LauncherPanel.close();
        const others = LauncherPanel.closeOthers();
        page = "apps";
        waiting = others || L.mustWait(launcherWasOpen, LauncherPanel.closedAt, Date.now(), LauncherPanel.settleMs);
        if (waiting)
            settle.restart();
        open = true;
    }

    function toggle() {
        // Same click-outside guard as PowerPanel: the key that opened it
        // arrives just after the grab cleared.
        if (!open && Date.now() - closedAt < 300)
            return;
        if (open)
            close();
        else
            show();
    }

    function close() {
        if (!open)
            return;
        open = false;
        waiting = false;
        closedAt = Date.now();
    }

    property real closedAt: 0

    // Windows its click-outside grab lets clicks through to: each bar (the
    // tray registers it; the window leaves the bar's strip to it) and an
    // open tray menu, so a tray icon's menu opens and is used over this.
    property var passWindows: []

    property Timer settle: Timer {
        interval: LauncherPanel.settleMs
        onTriggered: root.waiting = false
    }
}
