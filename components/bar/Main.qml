import QtQuick
import Quickshell

// One bar per monitor; plugging a monitor in or out adds or removes its bar.
Scope {
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
