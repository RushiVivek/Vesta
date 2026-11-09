import QtQuick
import qs.core

// A switch's knob: a white square outlined in ink.
Frame {
    InkBox {
        anchors.fill: parent
        fill: Theme.text
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 0
    }
}
