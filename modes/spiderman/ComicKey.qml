import QtQuick
import qs.core

// A key on the phone's navigation strip: a white square, edged in yellow
// (red while pressed or on), with an ink glyph.
Frame {
    id: root

    foreground: Theme.ink

    InkBox {
        anchors.fill: parent
        fill: Theme.text
        stroke: root.active ? Theme.accent : Theme.highlight
        strokeWidth: 2
        shadow: 0
    }
}
