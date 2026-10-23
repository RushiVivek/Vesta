import QtQuick
import qs.core

// Normal's motion: a quick fade with a small drop from above. Short enough
// to feel instant, present enough that things don't just blink in.
Choreography {
    id: root

    readonly property int offset: 8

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
            NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "y"; from: -root.offset; to: 0; duration: 160; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: hide
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: 120; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "y"; to: -root.offset; duration: 120; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
    }
}
