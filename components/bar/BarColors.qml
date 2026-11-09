pragma Singleton

import QtQuick
import Quickshell
import qs.core

// The colours that read on the bar, from the mode's bar frame: Normal's
// bar is the theme's base, so they're the theme's own; Spider-Man's bar is
// red, so its accent can't be red too. Every bar item draws with these
// instead of Theme's.
Singleton {
    // Never shown: only asked which colours go on it.
    readonly property ModeFrame frame: ModeFrame {
        role: "bar"
    }
    readonly property color foreground: frame.foreground
    readonly property color muted: frame.muted
    readonly property color emphasis: frame.emphasis
    readonly property color alert: frame.alert
    // Bolder text, where the bar asks for it (Spider-Man's red one).
    readonly property bool strong: frame.strong
}
