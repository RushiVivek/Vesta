//@ pragma UseQApplication

import QtQuick
import Quickshell
import qs.core

// Entry point. Loads each installed component from components/<name>/Main.qml;
// a component that isn't installed simply has no folder and is never named.
ShellRoot {
    Ipc {}

    Variants {
        model: Registry.components

        LazyLoader {
            required property string modelData
            active: true
            source: Qt.resolvedUrl("components/" + modelData + "/Main.qml")
        }
    }
}
