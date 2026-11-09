import QtQuick
import qs.core

// A tile, button, choice, tab or list row: a white box outlined in ink with
// bold ink capitals, yellow when on or picked (the first mockup's rows).
// A row Normal leaves see-through and unoutlined (a list entry not hovered
// or picked) stays empty, so lists don't become walls of boxes.
Frame {
    id: root

    // On, picked, or a main action (filled): yellow.
    readonly property bool lit: active || filled
    // A destructive action (delete): red, unless on or picked.
    readonly property bool danger: urgent && !lit
    readonly property bool drawn: lit || danger || color.a > 0 || borderWidth > 0

    // Ink capitals on the white box (white on a red one); with no box, the
    // text as written on the panel.
    foreground: danger ? "#ffffff" : drawn ? Theme.ink : textColor
    muted: danger ? Qt.rgba(1, 1, 1, 0.8) : drawn ? Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.7) : mutedColor
    capitalization: drawn ? Font.AllUppercase : Font.MixedCase
    strong: drawn

    InkBox {
        anchors.fill: parent
        visible: root.drawn
        fill: root.lit ? Theme.highlight : root.danger ? Theme.accent : Theme.text
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 0
        // Round by meaning (a hint from a round button) stays round.
        radius: Math.min(root.radius, Theme.radius)
    }
}
