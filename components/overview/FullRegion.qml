import QtQuick
import Quickshell

// A view's whole-window input region, minus the four 2x2 px hot-corner
// squares. The view is an Overlay layer mapped after the corner surfaces, so
// it would cover them; leaving the squares out lets the corner underneath
// keep hearing the pointer, so touching it again closes the view and it
// can't reopen one that just closed. Always cut, even without the hotcorners
// component: 2 px of an otherwise full-screen surface is not worth a branch.
Region {
    id: root

    // The window's content item.
    required property Item target
    readonly property real size_w: target.width
    readonly property real size_h: target.height

    x: 0
    y: 0
    width: size_w
    height: size_h

    regions: [
        Region { x: 0; y: 0; width: 2; height: 2; intersection: Intersection.Subtract },
        Region { x: root.size_w - 2; y: 0; width: 2; height: 2; intersection: Intersection.Subtract },
        Region { x: 0; y: root.size_h - 2; width: 2; height: 2; intersection: Intersection.Subtract },
        Region { x: root.size_w - 2; y: root.size_h - 2; width: 2; height: 2; intersection: Intersection.Subtract }
    ]
}
