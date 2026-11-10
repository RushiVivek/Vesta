import QtQuick

// Keeps a window mapped a moment after `when` turns false, so the mode's
// exit animation can play before it unmaps. Bind the window's `visible` to
// `active`.
//
// Written as a property set by hand, not `when || timer.running`: that
// expression is re-read the instant `when` drops, before anything can start
// the timer, and the window unmapped for a frame (it vanished, came back,
// then faded out).
QtObject {
    id: root

    property bool when: false
    // Longer than the slowest exit animation of the active mode
    // (ModeDef.lingerMs). Read with a default: unit tests have no Mode.
    property int duration: Mode.resolved?.("lingerMs") ?? 300
    // Set only by hand (a binding to `when` would drop with it).
    property bool active: false
    Component.onCompleted: active = when

    onWhenChanged: {
        if (when) {
            timer.stop();
            active = true;
        } else {
            timer.restart();
        }
    }

    property Timer timer: Timer {
        interval: root.duration
        onTriggered: root.active = false
    }
}
