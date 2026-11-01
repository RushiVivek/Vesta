pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Whether the overview or Alt+Tab is showing, and on which monitor. Lives in
// services so the hot corners and the bar can open it.
Singleton {
    id: root

    // "", "focus", "grid" or "alttab".
    property string view: ""
    // Name of the monitor it opened on; kept until it closes.
    property string monitor: ""

    // Opens `view`, closes it if it is already open, or switches to it from
    // another view (staying on the same monitor).
    function toggle(view: string) {
        if (root.view === view) {
            close();
            return;
        }
        if (root.view === "")
            root.monitor = Hyprland.focusedMonitor?.name ?? "";
        root.view = view;
    }

    function close() {
        root.view = "";
        root.monitor = "";
    }
}
