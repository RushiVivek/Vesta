import QtQuick
import qs.core

// A surface that moves itself (the broken-screen power menu): shown at
// once, and kept on screen after closing for `holdMs` so its own exit can
// play, then hidden.
Choreography {
    id: root

    property int holdMs: 700

    function apply() {
        if (!target)
            return;
        if (shown) {
            hide.stop();
            target.opacity = 1;
            target.visible = true;
        } else if (target.visible) {
            hide.restart();
        }
    }

    onShownChanged: apply()
    onTargetChanged: {
        if (target) {
            target.opacity = 1;
            target.visible = shown;
        }
    }

    Timer {
        id: hide
        interval: root.holdMs / root.speed
        onTriggered: {
            if (!root.shown && root.target)
                root.target.visible = false;
        }
    }
}
