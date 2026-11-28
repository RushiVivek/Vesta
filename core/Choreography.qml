import QtQuick

// Base for "how a thing appears and leaves" in a mode. ModeSurface hands it
// the item to move (`target`) and whether it should be showing (`shown`).
//
// Contract, so animations never get in the way:
// - animate only how `target` looks (opacity, scale, rotation, position
//   offset);
// - make `target` visible as soon as it starts showing, and invisible only
//   once the hide animation has finished;
// - divide every duration by `speed`;
// - never touch focus or `enabled`: input works mid-animation.
Item {
    property Item target: null
    property bool shown: false
    // What the thing comes out of (a bar button, the cursor...). May be null.
    property Item anchorItem: null
    // Why it's leaving, set before `shown` turns false: "clicked",
    // "cleared", "timeout", "closed" (by its app), "shot" (a screenshot
    // wants it gone at once), "swap" (the launcher switched forms), "dock"
    // (the phone moves to the dock), or "" (just closed). Also set before
    // `shown` turns true: "swap", "dock" (back from the dock), or "".
    property string reason: ""
    // It demands attention (an urgent notification).
    property bool urgent: false
    // The part of `target` that hangs (a panel inside a full-screen view);
    // null = all of it.
    property Item body: null
    // How far what the mode draws over `target` reaches in from its left
    // and right edges (a figure clinging to it), so its content can keep
    // clear. Screen px; nothing by default.
    property var cover: ({ left: 0, right: 0 })
    // Motion speed setting (0.5-2): divide every duration by this.
    // (A setting that reads as nothing, as in unit tests, is normal speed.)
    readonly property real speed: Math.max(0.5, Math.min(2, Number(Settings.motionSpeed) || 1))
}
