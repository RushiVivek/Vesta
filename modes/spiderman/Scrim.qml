import QtQuick
import qs.core

// The backdrop behind full-screen views: ink, as dark as Normal's dimming,
// with a faint halftone.
Frame {
    id: root

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, root.color.a)
    }
    Halftone {
        anchors.fill: parent
        strength: 0.06
    }
}
