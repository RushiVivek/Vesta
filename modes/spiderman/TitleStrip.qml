import QtQuick
import qs.core

// Behind a heading: a red caption box with white comic lettering.
Frame {
    inset: 3 // the shadow

    foreground: Theme.onAccent
    letterShadow: Theme.ink

    InkBox {
        anchors.fill: parent
        fill: Theme.accent
        stroke: Theme.ink
        strokeWidth: 2
        shadow: parent.inset
    }
}
