import QtQuick
import qs.core

// The bar: flat comic red with an ink edge on the side facing the windows.
Frame {
    id: root

    property bool barAtBottom: Settings.barPosition === "bottom"
    readonly property bool edgeAtTop: barAtBottom

    foreground: Theme.onAccent
    // Quieter text in full white too: anything less washes out on the red.
    muted: Theme.onAccent
    // Bolder text: thin letters get lost on the red.
    strong: true
    // The accent is the bar itself: yellow stands out on it instead, and
    // ink for alerts (low battery).
    emphasis: Theme.highlight
    alert: Theme.ink

    Rectangle {
        anchors.fill: parent
        color: Theme.accent
    }
    Rectangle {
        width: parent.width
        height: 3
        y: root.edgeAtTop ? 0 : parent.height - height
        color: Theme.ink
    }
}
