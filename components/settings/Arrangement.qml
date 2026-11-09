import QtQuick
import qs.core
import qs.services
import "../../services/lib/displays.js" as D

// Where the monitors that are on sit, scaled to fit. Drag one and let go:
// it snaps to the nearest edge of another and the change is tried (with the
// countdown). Sizes are logical, so a monitor at scale 2 looks half as big.
Rectangle {
    id: root

    readonly property var shown: Displays.monitors.filter(m => m.state.enabled)
    readonly property var box: D.bounds(shown)
    readonly property int pad: 12
    // View pixels per logical pixel.
    readonly property real factor: box.w > 0 && box.h > 0 ? Math.min((width - 2 * pad) / box.w, (height - 2 * pad) / box.h) : 1
    readonly property real offsetX: (width - box.w * factor) / 2
    readonly property real offsetY: (height - box.h * factor) / 2

    width: parent?.width ?? 0
    height: 170
    radius: Theme.radius
    color: Theme.surface

    Repeater {
        model: root.shown

        Rectangle {
            id: screenRect

            required property var modelData
            readonly property real homeX: root.offsetX + (modelData.x - root.box.x) * root.factor
            readonly property real homeY: root.offsetY + (modelData.y - root.box.y) * root.factor
            readonly property bool movable: root.shown.length > 1 && !Displays.confirming && !Displays.busy

            x: homeX
            y: homeY
            width: modelData.w * root.factor
            height: modelData.h * root.factor
            radius: Theme.corner(4)
            color: handle.drag.active ? Theme.overlay : Theme.base
            border.width: 1
            border.color: handle.drag.active ? Theme.accent : Theme.overlay
            z: handle.drag.active ? 1 : 0

            Text {
                anchors.centerIn: parent
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: screenRect.modelData.name
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
            }

            MouseArea {
                id: handle
                anchors.fill: parent
                enabled: screenRect.movable
                cursorShape: screenRect.movable ? Qt.SizeAllCursor : Qt.ArrowCursor
                drag.target: screenRect
                onReleased: {
                    if (!handle.drag.active && screenRect.x === screenRect.homeX && screenRect.y === screenRect.homeY)
                        return;
                    const m = screenRect.modelData;
                    const dropped = {
                        x: root.box.x + (screenRect.x - root.offsetX) / root.factor,
                        y: root.box.y + (screenRect.y - root.offsetY) / root.factor,
                        w: m.w,
                        h: m.h
                    };
                    const others = root.shown.filter(o => o.description !== m.description);
                    // About 10 view pixels pulls it into line with an edge.
                    const at = D.snap(dropped, others, 10 / root.factor);
                    // Back to its spot; a new position arrives with the re-read.
                    screenRect.x = Qt.binding(() => screenRect.homeX);
                    screenRect.y = Qt.binding(() => screenRect.homeY);
                    if (at !== null && (at.x !== m.x || at.y !== m.y))
                        Displays.setPosition(m.description, at.x, at.y);
                }
            }
        }
    }
}
