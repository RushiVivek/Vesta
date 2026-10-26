pragma Singleton

import QtQuick
import Quickshell

// Whether the wallpaper picker is open, and which view it shows. Lives in
// services so the Settings window can open it; it starts nothing by itself.
Singleton {
    id: root

    property bool open: false
    // "browse" (the picker) or "settings" (its options).
    property string view: "browse"

    function toggle() {
        // Same click-outside guard as QuickSettings: the key that opened it
        // arrives just after the grab cleared.
        if (!open && Date.now() - closedAt < 300)
            return;
        if (open)
            close();
        else
            open = true;
    }

    function show(page: string) {
        view = page === "settings" ? "settings" : "browse";
        open = true;
    }

    function close() {
        if (!open)
            return;
        open = false;
        view = "browse";
        closedAt = Date.now();
    }

    property real closedAt: 0
}
