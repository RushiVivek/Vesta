import QtQuick
import qs.core

// A small label box (an app's name, the date, a key hint): white, thinly
// inked, ink bold capitals, so it reads on any wallpaper.
Frame {
    id: root

    padding: 4
    foreground: Theme.ink
    muted: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.7)
    capitalization: Font.AllUppercase
    strong: true

    InkBox {
        anchors.fill: parent
        fill: Theme.text
        stroke: Theme.ink
        strokeWidth: 2
        shadow: 0
    }
}
