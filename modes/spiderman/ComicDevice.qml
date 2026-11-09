import QtQuick
import qs.core

// The phone: a red case, inked, with a hard shadow; its own rounded shape.
// Yellow-edged while it has the keyboard.
Frame {
    id: root

    inset: 6 // the shadow

    InkBox {
        anchors.fill: parent
        fill: Theme.accent
        stroke: root.active ? Theme.highlight : Theme.ink
        strokeWidth: 3
        shadow: parent.inset
        radius: root.radius
    }
}
