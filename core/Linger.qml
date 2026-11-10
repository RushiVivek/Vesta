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
    // At least this long (ms)...
    property int duration: 0
    // ...and never shorter than the active mode's slowest exit
    // (ModeDef.lingerMs), which runs slower at a lower Motion speed. Read
    // with defaults: unit tests have no Mode.
    property int modeMs: Mode.resolved?.("lingerMs") ?? 300
    property real speed: Math.max(0.5, Math.min(2, Number(Settings.motionSpeed) || 1))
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
        interval: Math.max(root.duration, root.modeMs / root.speed)
        onTriggered: root.active = false
    }
}
