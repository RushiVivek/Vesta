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
    // A live picture costs a capture per frame the window draws; a window
    // that draws nothing costs nothing. Only for windows on screen: a live
    // capture of a hidden window waits for damage Hyprland never reports,
    // so it never gets a second frame, even while the window draws.
    property bool live: false
    // For a window off screen: a fresh still every `poll` ms (0: never).
    // It draws while LiveHidden has it drawing.
    property int poll: 0
    // A picture taken before the window was moved here (WindowStills), shown
    // until the live one has a frame; "" for none.
    property url still: ""
    // The window the keys act on: drawn with a ring.
    property bool picked: false
    // Bumped when the window's picture should be taken again (Hyprland has
    // laid out its workspace anew after a move, see Windows.recaptures).
    property int recapture: 0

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
        radius: Theme.corner(4)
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

    Image {
        anchors.fill: parent
        source: held.url !== "" ? held.url : root.still
        visible: !shot.hasContent && source.toString() !== ""
        // Grabs are in memory: loaded at once, so swapping in doesn't flash.
        asynchronous: false
    }

    // The picture as it was, shown while a new capture starts, so taking it
    // again doesn't flash the icon.
    QtObject {
        id: held
        property var result: null
        property url url: ""
    }

    // A still asks for one new frame; a live picture is started again, as
    // a live capture keeps the old size after its window was resized.
    onRecaptureChanged: {
        if (!shot.hasContent || root.window === null)
            return;
        if (!root.live) {
            shot.captureFrame();
            return;
        }
        shot.grabToImage(r => {
            held.result = r;
            held.url = r.url;
            retry.blank = true;
            Qt.callLater(() => retry.blank = false);
        });
    }

    ScreencopyView {
        id: shot
        anchors.fill: parent
        captureSource: retry.blank ? null : (root.window?.toplevel?.wayland ?? null)
        live: root.live
        // The picture is drawn as if opaque: a see-through window (a
        // translucent terminal) punched holes through the whole overview to
        // the desktop behind. Drawn through a layer, its alpha blends over
        // the card instead.
        layer.enabled: true
        layer.smooth: true
        onHasContentChanged: {
            if (hasContent) {
                retry.tries = 0;
                held.result = null;
                held.url = "";
            }
        }
    }

    Timer {
        interval: Math.max(16, root.poll)
        repeat: true
        running: root.poll > 0 && !root.live && shot.hasContent
        onTriggered: shot.captureFrame()
    }

    // A picture without a frame starts its capture again, a few times. A
    // window moved here, or resized under the overview (its neighbour moved
    // away), loses its frame and none comes by itself; a fresh capture gets
    // the window's last frame (tried live: it comes back on the first retry).
    Timer {
        id: retry
        property bool blank: false
        property int tries: 0
        interval: 300
        repeat: true
        running: !shot.hasContent && root.window !== null && tries < 6
        onTriggered: {
            tries++;
            blank = true;
            Qt.callLater(() => retry.blank = false);
        }
    }

    // The picked window's ring, over the picture.
    Rectangle {
        anchors.fill: parent
        visible: root.picked
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
        radius: 4
        border.width: 3
        border.color: Theme.accent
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
