import QtQuick
import qs.core

// Behind the overview: the wallpaper, dimmed so the cards stand out. With no
// wallpaper (or while it loads) the theme's base colour shows instead.
Rectangle {
    id: root

    // The wallpaper's URL, or "" to let go of it while closed.
    property string source
    property real dim: 0.4

    color: Theme.base

    Image {
        anchors.fill: parent
        source: root.source
        // Decoded at screen size, not the file's.
        sourceSize.width: root.width
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
    }

    // The dimming: the mode's scrim (Normal: plain black).
    ModeFrame {
        anchors.fill: parent
        role: "scrim"
        radius: 0
        borderWidth: 0
        color: Qt.rgba(0, 0, 0, root.dim)
    }
}
