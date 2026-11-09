import QtQuick

// Base for a mode's workspace-switch animation (ModeDef.workspaceSwitch).
// SwitchStage puts one full-screen on each monitor and tells it what happens.
//
// Contract, so a switch is never lost:
// - lead(dir): a switch Vesta started on this monitor. Play the windup, then
//   emit fired() exactly once: that's when the shell dispatches the switch.
//   A lead() while one is winding up must not swallow the first fired().
// - follow(dir): a switch already under way (scroll, swipe, the overview,
//   a quick repeat). Never emits fired().
// - dir: 1 = the next workspace slides in from the right, -1 from the left.
// - busy: true from lead()/follow() until nothing is drawn; the window
//   only shows while busy.
// - divide every duration by `speed`; never take input or focus.
Item {
    property int dir: 1
    // Hyprland's workspace slide: the same curve and length, so the overlay
    // and the windows move together.
    property var curve: [0.5, 0, 0.3, 1.12]
    property int ms: 500
    // Motion speed setting (0.5-2): divide every duration by this.
    property real speed: 1
    property bool busy: false

    signal fired()

    function lead(d: int) {}
    function follow(d: int) {}
}
