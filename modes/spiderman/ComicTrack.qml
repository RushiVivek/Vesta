import QtQuick
import qs.core

// A slider's track (white, its fill drawn on top by the component) or a
// switch's (red when on, white when off); square and inked.
Frame {
    id: root

    InkBox {
        anchors.fill: parent
        fill: root.active ? Theme.accent : Theme.text
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 0
    }
}
