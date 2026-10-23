import QtQuick

// Base for "how a thing appears and leaves" in a mode. ModeSurface hands it
// the item to move (`target`) and whether it should be showing (`shown`).
//
// Contract, so animations never get in the way:
// - animate only how `target` looks (opacity, scale, position offset);
// - make `target` visible as soon as it starts showing, and invisible only
//   once the hide animation has finished;
// - never touch focus or `enabled`: input works mid-animation.
Item {
    property Item target: null
    property bool shown: false
    // What the thing comes out of (a bar button, the cursor...). May be null.
    property Item anchorItem: null
}
