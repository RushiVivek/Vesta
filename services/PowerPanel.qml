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

    // `outside`: closed by a click outside it (the focus grab cleared). Only
    // then is a toggle just after ignored, as that toggle is the same click;
    // a toggle, Esc or IPC close leaves the next toggle free to reopen.
    function close(outside) {
        if (!open)
            return;
        open = false;
        if (outside)
            closedAt = Date.now();
    }

    property real closedAt: 0
}
