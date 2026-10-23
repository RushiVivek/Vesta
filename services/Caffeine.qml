pragma Singleton

import QtQuick
import Quickshell

// Keeps the computer awake (no idle lock, screen-off or sleep) while on.
// The inhibitor itself needs a window, so it lives in the quick settings
// component (CaffeineInhibitor.qml). Always starts off: a forgotten
// caffeine would keep a laptop awake in a bag.
Singleton {
    property bool on: false

    function toggle() {
        on = !on;
    }
}
