import QtQuick
import qs.core

// An app on the phone's home screen: a square inked tile with a hard
// shadow, red, blue and yellow in turn (by its place, not the app's own
// colour, so the grid reads like a comic page).
Frame {
    id: root

    readonly property var fills: [Theme.accent, Theme.surface, Theme.highlight]
    readonly property color fillColor: fills[((index % 3) + 3) % 3]
    readonly property bool yellow: index % 3 === 2

    inset: 3 // the shadow
    foreground: yellow ? Theme.ink : "#ffffff"

    InkBox {
        anchors.fill: parent
        fill: root.fillColor
        stroke: Theme.ink
        strokeWidth: 3
        shadow: root.inset
    }
}
