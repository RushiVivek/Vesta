import QtQuick
import qs.core

// A normal little desktop. Also the fallback for anything another mode
// leaves out, so it must define every choreography kind.
ModeDef {
    name: "normal"
    displayName: "Normal"
    colors: null
    hyprLua: ""
    lockTheme: ""

    // Loaded by path: packs are created at runtime by core/Mode.qml, and
    // sibling files aren't visible as types from there.
    readonly property Component fadeSlide: Qt.createComponent(Qt.resolvedUrl("FadeSlide.qml"))
    choreographies: ({ bar: fadeSlide, panel: fadeSlide, popup: fadeSlide })
}
