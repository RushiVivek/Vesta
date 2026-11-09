import QtQuick
import qs.core

// An inner box that stands out (an overview workspace, a stat card): its
// own fill, inked; the active one outlined in yellow.
Frame {
    id: root

    InkBox {
        anchors.fill: parent
        fill: root.color
        stroke: root.active ? Theme.highlight : Theme.ink
        strokeWidth: root.active ? 3 : 2
        shadow: 3
    }
}
