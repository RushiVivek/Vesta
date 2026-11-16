import QtQuick
import Quickshell
import Quickshell.Wayland

// A still picture of the monitor this window is on, for Shatter to cut up.
// Kept in its own file, loaded by path: the Quickshell imports don't exist
// under the unit tests, and without it Shatter falls back to plain glass.
Item {
    id: root

    // What to fill a shape with (ShapePath.fillItem); `sharp` for a shape
    // drawn into Shatter's double-resolution glass, which places a fill by
    // its pixel size.
    readonly property Item texture: still
    readonly property Item sharp: still2x
    readonly property bool hasContent: shot.hasContent

    // Take a new still; `hasContent` turns true when it is in.
    function capture() {
        shot.captureSource = QsWindow.window?.screen ?? null;
    }

    function clear() {
        shot.captureSource = null;
    }

    // The compositor draws the pointer into the capture whatever
    // `paintCursor` says, so Shatter hides the pointer first.
    ScreencopyView {
        id: shot
        anchors.fill: parent
        visible: false
        live: false
        paintCursor: false
        captureSource: null
    }
    ShaderEffectSource {
        id: still
        anchors.fill: parent
        sourceItem: shot
        visible: false
    }
    ShaderEffectSource {
        id: still2x
        anchors.fill: parent
        sourceItem: shot
        textureSize: Qt.size(width * 2, height * 2)
        visible: false
    }
}
