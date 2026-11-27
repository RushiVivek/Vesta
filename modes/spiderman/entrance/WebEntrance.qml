import QtQuick
import qs.core

// Base for Spider-Man's web entrances (the app grid, the wallpaper picker,
// the centre phone). An entrance sets `enter` and `leave`, its full
// animations: they move `moved` (the body, or the whole target) and draw
// their own extras. The rest is here:
// - a swap or docking (`plainReasons`) gets Normal's plain fade and slide;
// - a screenshot ("shot") hides it at once;
// - whatever happens, `moved` is put back to rest (scale, turn, opacity)
//   before a plain path, on a new target and when the entrance goes away
//   (a mode switch mid-entrance); entrances that add more reset it in
//   `onResetting`.
Choreography {
    id: root

    property var plainReasons: ["swap", "dock"]
    // The plain path: Normal's fade and slide from `plainOffset` px (FadeSlide).
    property int plainOffset: -8
    property int plainInMs: 160
    property int plainOutMs: 120
    readonly property Item moved: body ?? target
    property Animation enter: null
    property Animation leave: null
    readonly property bool running: (enter?.running ?? false) || (leave?.running ?? false)
        || plainIn.running || plainOut.running

    // Put back what the entrance changed beyond `moved`'s scale, turn and opacity.
    signal resetting

    function stopAll() {
        enter?.stop();
        leave?.stop();
        plainIn.stop();
        plainOut.stop();
    }

    function reset() {
        if (moved) {
            moved.scale = 1;
            moved.rotation = 0;
            moved.opacity = 1;
        }
        resetting();
    }

    function snap() {
        stopAll();
        reset();
        target.y = 0;
        target.visible = shown;
        target.opacity = shown ? 1 : 0;
    }

    onShownChanged: {
        if (!target)
            return;
        stopAll();
        const plain = plainReasons.indexOf(reason) !== -1;
        if (shown) {
            reset();
            target.visible = true;
            if (plain) {
                plainIn.restart();
            } else {
                target.y = 0;
                enter.restart();
            }
        } else if (reason === "shot") {
            snap();
        } else if (plain) {
            reset();
            plainOut.restart();
        } else {
            leave.restart();
        }
    }

    // A freshly loaded choreography (startup, or a mode switch) takes over
    // without playing an entrance.
    onTargetChanged: {
        if (target)
            snap();
    }

    Component.onDestruction: {
        if (target)
            snap();
    }

    // Normal's motion (FadeSlide), for swaps and docking.
    SequentialAnimation {
        id: plainIn
        PropertyAction { target: root.target; property: "visible"; value: true }
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: root.plainInMs / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "y"; from: root.plainOffset; to: 0; duration: root.plainInMs / root.speed; easing.type: Easing.OutCubic }
        }
    }
    SequentialAnimation {
        id: plainOut
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: root.plainOutMs / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root.target; property: "y"; to: root.plainOffset; duration: root.plainOutMs / root.speed; easing.type: Easing.InCubic }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
        PropertyAction { target: root.target; property: "y"; value: 0 }
    }
}
