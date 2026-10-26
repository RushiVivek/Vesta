import QtQuick
import qs.core

// Normal's motion: a fade with a small slide. `offset` is where it slides
// in from (negative: from above, positive: from below); the defaults are
// short enough to feel instant, present enough that things don't blink in.
Choreography {
    id: root

    property int offset: -8
    property int inDuration: 160
    property int outDuration: 120

    onShownChanged: {
        if (!target)
            return;
        if (shown) {
            hide.stop();
            show.restart();
        } else {
            show.stop();
            hide.restart();
        }
    }

    // A freshly loaded choreography (startup, or after a mode switch) takes
    // over without replaying an entrance.
    onTargetChanged: {
        if (!target)
            return;
        target.visible = shown;
        target.opacity = shown ? 1 : 0;
        target.y = 0;
    }

    SequentialAnimation {
        id: show
        PropertyAction { target: root.target; property: "visible"; value: true }
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: root.inDuration / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "y"; from: root.offset; to: 0; duration: root.inDuration / root.speed; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: hide
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: root.outDuration / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "y"; to: root.offset; duration: root.outDuration / root.speed; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
    }
}
