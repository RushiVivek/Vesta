import QtQuick
import qs.core

// The phone: a red case with an even ink outline, its own rounded shape.
// Yellow-edged while it has the keyboard. No hard shadow: offset behind a
// rounded case it peeks out at two corners and looks like a crooked second
// outline (the phone keeps its soft drop shadow).
Frame {
    id: root

    InkBox {
        anchors.fill: parent
        fill: Theme.accent
        stroke: root.active ? Theme.highlight : Theme.ink
        strokeWidth: 4
        shadow: 0
        radius: root.radius
    }
}
