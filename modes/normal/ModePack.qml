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

    readonly property Component fadeSlide: Component { FadeSlide {} }
    choreographies: ({ bar: fadeSlide, panel: fadeSlide, popup: fadeSlide })
}
