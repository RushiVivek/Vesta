pragma Singleton

import QtQuick
import Quickshell

// Whether the quick settings panel is open, and which page it shows. Lives
// in services (not the component) so the bar can open it; it starts nothing
// by itself, so reading it from a bar-only install is harmless.
Singleton {
    id: root

    property bool open: false
    // "main", "wifi" or "bluetooth".
    property string view: "main"

    function toggle() {
        // Clicking the bar icon while the panel is open first counts as a
        // click outside it (which closes it); the icon's own click then
        // arrives a moment later and must not reopen it.
        if (!open && Date.now() - closedAt < 300)
            return;
        if (open)
            close();
        else
            open = true;
    }

    function show(page: string) {
        view = page;
        open = true;
    }

    function close() {
        if (!open)
            return;
        open = false;
        view = "main";
        closedAt = Date.now();
    }

    property real closedAt: 0
}
