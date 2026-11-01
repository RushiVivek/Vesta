import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

// One window drawn small: a picture of it, or its app icon when there is
// none yet (a window never shown has drawn nothing). The card places and
// sizes it. A click or a drag is reported, never acted on here, so the focus
// view and the grid each decide what they mean.
Item {
    id: root

    // A Windows.list entry.
    property var window
    // Live pictures cost a capture per frame: only for the workspace that's
    // showing. Hidden windows don't draw anyway, so a still is all they have.
    property bool live: false

    signal clicked()
    signal dragStarted(point scenePos)
    signal dragMoved(point scenePos)
    signal dragEnded(point scenePos)

    // Where in the tile it was grabbed (0-1 each way), so the ghost the view
    // draws keeps the same spot under the pointer.
    property point grab: Qt.point(0.5, 0.5)
    readonly property bool dragging: mouse.dragging

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        radius: 4
        visible: !shot.hasContent

        Image {
            anchors.centerIn: parent
            width: Math.min(48, parent.width * 0.5, parent.height * 0.5)
            height: width
            sourceSize.width: 96
            sourceSize.height: 96
            source: {
                const c = root.window?.appClass ?? "";
                const entry = c !== "" ? DesktopEntries.heuristicLookup(c) : null;
                return Quickshell.iconPath(entry?.icon ?? c.toLowerCase(), "application-x-executable");
            }
        }
    }

    ScreencopyView {
        id: shot
        anchors.fill: parent
        captureSource: root.window?.toplevel?.wayland ?? null
        live: root.live
        // The picture is drawn as if opaque: a see-through window (a
        // translucent terminal) punched holes through the whole overview to
        // the desktop behind. Drawn through a layer, its alpha blends over
        // the card instead.
        layer.enabled: true
        layer.smooth: true
    }

    // A MouseArea rather than Tap/DragHandlers: it takes the press for
    // itself, so a click on a window never also counts as a click on the
    // card under it.
    MouseArea {
        id: mouse
        anchors.fill: parent
        property point pressedAt
        property bool dragging: false

        onPressed: event => {
            pressedAt = Qt.point(event.x, event.y);
            dragging = false;
        }
        onPositionChanged: event => {
            const scene = mapToItem(null, event.x, event.y);
            if (!dragging && Math.hypot(event.x - pressedAt.x, event.y - pressedAt.y) > 8) {
                dragging = true;
                root.grab = Qt.point(pressedAt.x / Math.max(1, width), pressedAt.y / Math.max(1, height));
                root.dragStarted(scene);
            }
            if (dragging)
                root.dragMoved(scene);
        }
        onReleased: event => {
            if (dragging) {
                dragging = false;
                root.dragEnded(mapToItem(null, event.x, event.y));
            } else {
                root.clicked();
            }
        }
        // The press was taken away (the window closing mid-drag ends it
        // elsewhere): a drop on nothing.
        onCanceled: {
            if (dragging) {
                dragging = false;
                root.dragEnded(Qt.point(-1, -1));
            }
        }
    }
}
