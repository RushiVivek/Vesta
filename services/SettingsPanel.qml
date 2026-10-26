pragma Singleton

import QtQuick
import Quickshell

// Whether the Settings window is open, and which page it shows. Lives in
// services (not the component) so quick settings can open it; it starts
// nothing by itself.
Singleton {
    id: root

    property bool open: false
    // Page id; the window falls back to "look" for one it doesn't have.
    property string page: "look"

    function toggle() {
        // Same click-outside guard as QuickSettings: the key or button that
        // opened it arrives just after the grab cleared.
        if (!open && Date.now() - closedAt < 300)
            return;
        if (open)
            close();
        else
            open = true;
    }

    function show(name: string) {
        page = name !== "" ? name : "look";
        open = true;
    }

    function close() {
        if (!open)
            return;
        open = false;
        closedAt = Date.now();
    }

    property real closedAt: 0
}
