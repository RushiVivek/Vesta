import QtQuick
import qs.core

// Behind a heading: a red caption box with white comic lettering.
Frame {
    foreground: Theme.onAccent

    InkBox {
        anchors.fill: parent
        fill: Theme.accent
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 3
    }
}
