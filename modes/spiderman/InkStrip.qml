import QtQuick
import qs.core

// A bar across the phone's screen (status bar, navigation): solid ink,
// with bold white on it.
Frame {
    foreground: "#ffffff"
    muted: Qt.rgba(1, 1, 1, 0.75)
    strong: true

    Rectangle {
        objectName: "strip"
        anchors.fill: parent
        color: Theme.ink
    }
}
