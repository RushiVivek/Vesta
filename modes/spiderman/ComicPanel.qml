import QtQuick
import qs.core

// Panels, menus and the OSD: a navy comic panel with faint halftone, a
// thick ink outline and a hard shadow.
Frame {
    inset: 6 // the shadow

    InkBox {
        anchors.fill: parent
        fill: Theme.base
        stroke: Theme.ink
        strokeWidth: 3
        shadow: parent.inset
        dots: 0.12
    }
}
