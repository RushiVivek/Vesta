import QtQuick
import qs.core // explicit: tests swap in stand-in singletons (tests/stubs)

// Put this where a component would draw its own background. The active mode
// decides how it's drawn (its frame for `role`); the component gives the
// state and, as hints, what Normal draws. Its children are the content and
// sit on top; switching mode swaps only the frame behind them, so focus,
// keys and scroll positions survive.
Item {
    id: root

    property string role
    property bool active: false
    property bool urgent: false
    property bool filled: false
    property int index: 0

    // Hints: Normal's look for this component (see Frame).
    property real radius: Theme.radius
    property color color: Theme.base
    property color borderColor: Theme.overlay
    property real borderWidth: 1
    property color textColor: Theme.text
    property color mutedColor: Theme.subtext

    // Tests set it directly; null draws nothing.
    property Component frame: Mode.frame(role)

    // Colours to draw the content in, and extra height the frame needs.
    readonly property color foreground: loader.item ? loader.item.foreground : textColor
    readonly property color muted: loader.item ? loader.item.muted : mutedColor
    readonly property color heading: loader.item ? loader.item.heading : textColor
    readonly property color letterShadow: loader.item ? loader.item.letterShadow : "transparent"
    readonly property int capitalization: loader.item ? loader.item.capitalization : Font.MixedCase
    readonly property bool strong: loader.item ? loader.item.strong : false
    readonly property color emphasis: loader.item ? loader.item.emphasis : Theme.accent
    readonly property color alert: loader.item ? loader.item.alert : Theme.urgent
    readonly property int extraHeight: loader.item ? loader.item.extraHeight : 0
    readonly property int inset: loader.item ? loader.item.inset : 0
    // The component applies these itself (rotation, margins), where it
    // makes sense for it.
    readonly property real tilt: loader.item ? loader.item.tilt : 0
    readonly property int padding: loader.item ? loader.item.padding : 0
    readonly property real letterSpacing: loader.item ? loader.item.letterSpacing : 0

    default property alias content: holder.data

    Loader {
        id: loader
        anchors.fill: parent
        z: -1
        sourceComponent: root.frame
        onLoaded: {
            item.role = Qt.binding(() => root.role);
            item.active = Qt.binding(() => root.active);
            item.urgent = Qt.binding(() => root.urgent);
            item.filled = Qt.binding(() => root.filled);
            item.index = Qt.binding(() => root.index);
            item.radius = Qt.binding(() => root.radius);
            item.color = Qt.binding(() => root.color);
            item.borderColor = Qt.binding(() => root.borderColor);
            item.borderWidth = Qt.binding(() => root.borderWidth);
            item.textColor = Qt.binding(() => root.textColor);
            item.mutedColor = Qt.binding(() => root.mutedColor);
        }
    }

    Item {
        id: holder
        anchors.fill: parent
    }
}
