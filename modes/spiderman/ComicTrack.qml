import QtQuick
import qs.core

// A slider's track (white, its fill drawn on top by the component) or a
// switch's (red when on, white when off); square and inked.
Frame {
    id: root

    // A fill drawn on the white track (a song's progress) in red.
    foreground: Theme.accent

    InkBox {
        anchors.fill: parent
        fill: root.active ? Theme.accent : Theme.text
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 0
    }
}
