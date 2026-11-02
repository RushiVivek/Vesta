pragma Singleton

import QtQuick
import Quickshell

// Whether the power screen is open. Lives in services (not the component) so
// quick settings can open it; it starts nothing by itself.
Singleton {
    id: root

    property bool open: false

    function toggle() {
        // Same click-outside guard as SettingsPanel: the key or button that
        // opened it arrives just after the grab cleared.
        if (!open && Date.now() - closedAt < 300)
            return;
        if (open)
            close();
        else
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
