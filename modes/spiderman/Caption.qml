import QtQuick
import qs.core

// A comic caption box (the phone's time, a ringing alarm): yellow, inked,
// over a second yellow plate peeking out below and to the right (a stacked
// panel rather than a black shadow). Red lettering with an ink drop, the
// letters a little apart. The component may set it at a slant (tilt).
Frame {
    id: root

    inset: 6 // how far the plate peeks out
    tilt: -2
    padding: 8
    letterSpacing: 3
    foreground: Theme.accent
    heading: Theme.accent
    letterShadow: Theme.ink
    muted: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.75)

    readonly property color stroke: urgent ? Theme.accent : Theme.ink

    // The plate underneath: a deeper yellow, so the two read apart.
    Rectangle {
        objectName: "plate"
        x: root.inset
        y: root.inset
        width: root.width - root.inset
        height: root.height - root.inset
        antialiasing: true
        color: Qt.darker(Theme.highlight, 1.18)
        border.width: 3
        border.color: root.stroke
    }

    InkBox {
        anchors.fill: parent
        anchors.rightMargin: root.inset
        anchors.bottomMargin: root.inset
        fill: Theme.highlight
        stroke: root.stroke
        strokeWidth: 3
        shadow: 0
    }
}
