import QtQuick
import qs.core

// A comic caption box (the phone's time, a ringing alarm): yellow, inked,
// with a hard shadow, red lettering with an ink drop. The component may
// set it at a slant (tilt) where that suits it.
Frame {
    id: root

    inset: 4 // the shadow
    tilt: -2
    padding: 8
    foreground: Theme.accent
    heading: Theme.accent
    letterShadow: Theme.ink
    muted: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.75)

    InkBox {
        anchors.fill: parent
        fill: Theme.highlight
        stroke: root.urgent ? Theme.accent : Theme.ink
        strokeWidth: 3
        shadow: root.inset
    }
}
