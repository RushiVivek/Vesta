import QtQuick
import qs.core

// Panels, menus and the OSD: a blue comic panel with halftone dots, a
// thick ink outline and a hard shadow.
Frame {
    inset: 6 // the shadow

    InkBox {
        anchors.fill: parent
        // Comic blue, a step under the surface blue that rows and buttons
        // inside use, so they still stand out.
        fill: Qt.tint(Theme.base, Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.55))
        stroke: Theme.ink
        strokeWidth: 3
        shadow: parent.inset
        dots: 0.16
    }
}
