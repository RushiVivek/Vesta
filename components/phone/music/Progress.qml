import QtQuick
import qs.core
import qs.services
import "../../../services/lib/media.js" as M

// The progress bar with elapsed / total time. When the player can seek,
// dragging it moves a preview and the song jumps there on release.
Column {
    id: root

    // While dragging: where the release would seek to (0..1), else -1.
    property real dragging: -1
    readonly property real shown: dragging >= 0 ? dragging : M.progress(Media.position, Media.length)

    spacing: 4

    Item {
        width: parent.width
        height: 16

        ModeFrame {
            id: bar
            role: "track"
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            borderWidth: 0
            color: Qt.rgba(1, 1, 1, 0.25)
            textColor: "white"

            // The part played, in what reads on the track.
            Rectangle {
                width: parent.width * root.shown
                height: parent.height
                radius: bar.radius
                color: bar.foreground
            }
        }

        ModeFrame {
            role: "knob"
            borderWidth: 0
            visible: Media.canSeek
            x: parent.width * root.shown - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: "white"
        }

        MouseArea {
            anchors.fill: parent
            enabled: Media.canSeek
            cursorShape: Qt.PointingHandCursor
            function at(x) {
                return Math.max(0, Math.min(1, x / width));
            }
            onPressed: mouse => root.dragging = at(mouse.x)
            onPositionChanged: mouse => root.dragging = at(mouse.x)
            onReleased: {
                Media.seek(root.dragging * Media.length);
                root.dragging = -1;
            }
            onCanceled: root.dragging = -1
        }
    }

    Item {
        width: parent.width
        height: elapsed.implicitHeight

        Text {
            id: elapsed
            text: M.clock(root.dragging >= 0 ? root.dragging * Media.length : Media.position)
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
        }
        Text {
            anchors.right: parent.right
            visible: Media.length > 0
            text: M.clock(Media.length)
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
        }
    }
}
