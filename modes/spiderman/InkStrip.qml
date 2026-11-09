import QtQuick
import qs.core

// A bar across the phone's screen (status bar, navigation): solid ink,
// with bold white on it, ruled in yellow.
Frame {
    foreground: "#ffffff"
    muted: Qt.rgba(1, 1, 1, 0.75)
    strong: true

    Rectangle {
        objectName: "strip"
        anchors.fill: parent
        color: Theme.ink
    }
    // A yellow rule along both long edges: the one against the screen's
    // content shows (the other is cut by the screen's rounded edge).
    Rectangle {
        objectName: "edge"
        width: parent.width
        height: 2
        color: Theme.highlight
    }
    Rectangle {
        y: parent.height - height
        width: parent.width
        height: 2
        color: Theme.highlight
    }
}
