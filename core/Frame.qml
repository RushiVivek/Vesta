import QtQuick
import qs.core // explicit: tests swap in stand-in singletons (tests/stubs)

// Base for "how a surface is drawn" in a mode (ModeDef.frames). ModeFrame
// loads one behind a component's content and hands it the role, the state
// and the hints.
//
// Contract:
// - background only: no MouseArea, no focus, no `enabled`; input belongs to
//   the content on top;
// - draw inside your own bounds (windows clip anything outside), so a
//   shadow or a tail takes room from the inside;
// - the hints are what Normal draws for this component; a mode may use
//   them (a round button staying round) or ignore them.
Item {
    property string role
    property bool active: false
    property bool urgent: false
    // Has content (a workspace with windows).
    property bool filled: false
    // Its place in a row of the same thing (an app on the home screen), for
    // a mode that varies them in turn.
    property int index: 0

    // Hints.
    property real radius: 0
    property color color: "transparent"
    property color borderColor: "transparent"
    property real borderWidth: 0
    property color textColor: "white"
    property color mutedColor: "gray"

    // What the frame tells the content: the colours that read on it (text,
    // quieter text, an accent, an alert), and how much taller than its
    // content it needs to be (a speech bubble's tail).
    property color foreground: textColor
    property color muted: mutedColor
    // A heading on it (a notification's title), and an ink drop under
    // heading letters (transparent: none).
    property color heading: foreground
    property color letterShadow: "transparent"
    // How text on it is set: in capitals and/or bolder (a comic button's
    // label), or as the component writes it.
    property int capitalization: Font.MixedCase
    property bool strong: false
    property color emphasis: Theme.accent
    property color alert: Theme.urgent
    property int extraHeight: 0
    // How far its drawing (a hard shadow) reaches in from the right and
    // bottom edges beyond the left and top: content shifts its far edge in
    // by this much to keep even margins.
    property int inset: 0
    // Degrees to turn the component by (a comic caption set at a slant),
    // and room to keep around its content (a box drawn around a label).
    property real tilt: 0
    property int padding: 0
    // Extra room between letters on it (a caption's big numbers).
    property real letterSpacing: 0
}
