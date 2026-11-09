import QtQuick
import qs.core

// An inner box that stands out (an overview workspace, a stat card, the
// phone): its own fill and shape (Theme.radius is 0 here, so most are
// square; the phone stays rounded), inked; the active one outlined in yellow.
Frame {
    inset: 3 // the shadow

    id: root

    InkBox {
        anchors.fill: parent
        fill: root.color
        stroke: root.active ? Theme.highlight : Theme.ink
        strokeWidth: root.active ? 3 : 2
        shadow: parent.inset
        radius: root.radius
    }
}
