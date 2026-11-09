//@ pragma UseQApplication

import QtQuick
import Quickshell
import qs.core
// Quickshell only registers qs.* modules that this file imports, so every
// shared module components may use is imported here.
import qs.services

// Entry point. Loads each installed component from components/<name>/Main.qml;
// a component that isn't installed simply has no folder and is never named.
ShellRoot {
    // Singletons start on first use; Hypr has to run from the start to keep
    // Hyprland in step with the mode, so it's touched here.
    readonly property var hypr: Hypr
    // ModeLook too: it puts the user's wallpaper and cursor back after a
    // crash mid-mode, and re-applies the cursor at startup.
    readonly property var modeLook: ModeLook
    // Keeps you on the workspace you switched to while a panel held the
    // keyboard (it must watch from the start).
    readonly property var focusReturn: FocusReturn

    Ipc {}
    // A mode's workspace-switch animation (ModeDef.workspaceSwitch).
    SwitchStage {}

    Variants {
        model: Registry.components

        LazyLoader {
            required property string modelData
            active: true
            source: Qt.resolvedUrl("components/" + modelData + "/Main.qml")
        }
    }
}
