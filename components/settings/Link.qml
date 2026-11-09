import QtQuick
import qs.core

// An underlined action under a group of rows ("Reset to default", "Add
// app"): click it, or Tab to it and press Space or Enter.
Text {
    id: root

    signal clicked

    activeFocusOnTab: true
    color: Theme.accent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.body(12)
    font.underline: true

    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: root.clicked()
    }
    FocusRing {
        on: root.activeFocus
        radius: Theme.corner(4)
    }
}
