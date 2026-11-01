import QtQuick
import qs.core

// Normal's overview motion: the desktop zooms out into its card and back.
// Shown means scale 1 at no offset; hidden means scaled up by `k` so the
// anchor card (the workspace being opened from or gone to) fills the
// screen. Every animation runs from the current values, so a reversal
// mid-way carries on from where it is instead of jumping.
Choreography {
    id: root

    property int inDuration: 300
    property int outDuration: 240
    // The fade sits at the desktop end of the zoom, so the card never pops.
    property int fadeDuration: 80

    // The hidden pose for the current anchor: how much bigger the content
    // must be for the card to cover the screen, and the shift that puts the
    // card's centre on the screen's centre. Read once per animation start.
    function pose() {
        const a = root.anchorItem;
        if (!a || !root.target || a.width <= 0)
            return { k: 1, x: 0, y: 0 };
        const t = root.target;
        const k = t.width / a.width;
        const c = a.mapToItem(t, a.width / 2, a.height / 2);
        return { k: k, x: -k * (c.x - t.width / 2), y: -k * (c.y - t.height / 2) };
    }

    onShownChanged: {
        if (!target)
            return;
        hide.stop();
        show.stop();
        const p = pose();
        if (shown) {
            // Fully hidden: start from the zoomed-in desktop. Mid-way out:
            // carry on from here.
            if (!target.visible) {
                target.scale = p.k;
                target.x = p.x;
                target.y = p.y;
                target.opacity = 0;
            }
            show.restart();
        } else {
            hideScale.to = p.k;
            hideX.to = p.x;
            hideY.to = p.y;
            hide.restart();
        }
    }

    // A freshly loaded choreography (startup, mode switch) takes over in
    // place without replaying anything.
    onTargetChanged: {
        if (!target)
            return;
        target.visible = shown;
        target.opacity = shown ? 1 : 0;
        target.scale = 1;
        target.x = 0;
        target.y = 0;
    }

    // Unloaded (Reduce motion turned on, another mode): leave the content
    // at rest, not zoomed in where the last exit left it.
    Component.onDestruction: {
        if (!target)
            return;
        target.scale = 1;
        target.x = 0;
        target.y = 0;
    }

    SequentialAnimation {
        id: show
        PropertyAction { target: root.target; property: "visible"; value: true }
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "scale"; to: 1; duration: root.inDuration / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "x"; to: 0; duration: root.inDuration / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "y"; to: 0; duration: root.inDuration / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: root.fadeDuration / root.speed }
        }
    }

    SequentialAnimation {
        id: hide
        ParallelAnimation {
            NumberAnimation { id: hideScale; target: root.target; property: "scale"; duration: root.outDuration / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { id: hideX; target: root.target; property: "x"; duration: root.outDuration / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { id: hideY; target: root.target; property: "y"; duration: root.outDuration / root.speed; easing.type: Easing.InCubic }
            SequentialAnimation {
                PauseAnimation { duration: (root.outDuration - root.fadeDuration) / root.speed }
                NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: root.fadeDuration / root.speed }
            }
        }
        PropertyAction { target: root.target; property: "visible"; value: false }
    }
}
