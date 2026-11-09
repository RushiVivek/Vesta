import QtQuick
import qs.core

// A standalone button (the power ring's). Keeps its shape (a round button
// stays round); inked with a hard shadow, yellow when picked.
Frame {
    inset: 4 // the shadow

    id: root

    foreground: active ? Theme.ink : textColor

    InkBox {
        anchors.fill: parent
        fill: root.active ? Theme.highlight : Theme.surface
        stroke: Theme.ink
        strokeWidth: 3
        shadow: parent.inset
        radius: root.radius
    }
}
