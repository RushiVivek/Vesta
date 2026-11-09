import QtQuick
import qs.core

// Panels, menus and the OSD: a navy comic panel with faint halftone, a
// thick ink outline and a hard shadow.
Frame {
    InkBox {
        anchors.fill: parent
        fill: Theme.base
        stroke: Theme.ink
        strokeWidth: 3
        shadow: 6
        dots: 0.12
    }
}
