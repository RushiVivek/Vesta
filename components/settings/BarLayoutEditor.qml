import QtQuick
import qs.core
import "../../services/lib/barlayout.js" as B

// Where each bar item sits: drag an item into Left, Center or Right (top to
// bottom = left to right on the bar), or into Unused to take it off the bar.
Item {
    id: root

    readonly property var layout: B.normalize(Settings.barLayout, Settings.barHidden)
    readonly property var names: ({
        vesta: "Vesta icon", workspaces: "Workspaces", clock: "Clock", media: "Media",
        tray: "Tray", bell: "Notifications", indicators: "Status icons"
    })

    // The item being dragged ("" when none), drawn by `ghost` under the pointer.
    property string dragging: ""

    width: parent?.width ?? 0
    implicitHeight: zones.height + 8 + unused.height

    Row {
        id: zones
        width: parent.width
        spacing: 8

        Repeater {
            model: B.ZONES

            Box {
                required property string modelData
                zone: modelData
                title: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                items: root.layout[modelData]
                width: (zones.width - 16) / 3
                height: 44 + B.ITEMS.length * 34
            }
        }
    }

    Box {
        id: unused
        y: zones.height + 8
        width: parent.width
        zone: "unused"
        title: "Unused"
        items: B.unused(root.layout)
        wrap: true
        height: 44 + Math.max(1, Math.ceil(items.length / 3)) * 34
    }

    // A labelled box of items. `wrap` lays them out across (Unused) instead
    // of down (the three bar sides).
    component Box: ModeFrame {
        id: box
        role: "card"
        property string zone
        property string title
        property var items: []
        property bool wrap: false
        radius: Theme.radius - 2
        color: Theme.surface
        borderWidth: 1
        borderColor: hover.containsDrag ? Theme.accent : "transparent"

        // Where an item dropped at `y` (or `x` when wrapping), in this box's
        // coordinates, lands among the others.
        function indexAt(px, py) {
            let i = 0;
            for (let k = 0; k < chips.count; k++) {
                const c = chips.itemAt(k);
                if (!c || c.name === root.dragging)
                    continue;
                const p = c.mapToItem(box, c.width / 2, c.height / 2);
                if (box.wrap ? p.x < px && p.y < py + c.height : p.y < py)
                    i++;
            }
            return i;
        }

        ModeTitle {
            x: 10
            y: 8
            text: box.title
            textColor: Theme.subtext
            pixelSize: 11
            capitalization: Font.AllUppercase
        }

        Flow {
            x: 8
            y: 30
            width: box.width - 16
            spacing: 4
            flow: box.wrap ? Flow.LeftToRight : Flow.TopToBottom

            Repeater {
                id: chips
                model: box.items

                Chip {
                    required property string modelData
                    name: modelData
                    width: box.wrap ? (box.width - 16 - 8) / 3 : box.width - 16
                }
            }
        }

        DropArea {
            id: hover
            anchors.fill: parent
            keys: ["vesta-bar-item"]
            // Saved just after the drop: saving rebuilds the lists, which
            // would destroy the dragged chip before its release handler
            // finishes (and it would stay greyed out).
            onDropped: drop => {
                const next = B.move(root.layout, root.dragging, box.zone, box.indexAt(drop.x, drop.y));
                Qt.callLater(() => Settings.barLayout = next);
            }
        }
    }

    // One item. Pressing and moving starts a drag of the ghost copy; the
    // chip itself stays put (it lives in a laid-out list).
    component Chip: ModeFrame {
        id: chip
        role: "control"
        borderWidth: 0
        property string name
        height: 30
        radius: Theme.radius - 4
        color: mouse.containsMouse ? Theme.overlay : Theme.base
        opacity: root.dragging === name ? 0.35 : 1

        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 10
            text: "⠿  " + (root.names[chip.name] ?? chip.name)
            color: chip.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: chip.capitalization
            font.weight: chip.strong ? Font.ExtraBold : Font.Normal
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            // The page scrolls; without this it would take the drag.
            preventStealing: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: ghost
            drag.threshold: 4
            onPressed: {
                const p = chip.mapToItem(root, 0, 0);
                ghost.x = p.x;
                ghost.y = p.y;
                ghost.width = chip.width;
                ghost.label = root.names[chip.name] ?? chip.name;
                root.dragging = chip.name;
            }
            onReleased: {
                if (ghost.Drag.active)
                    ghost.Drag.drop();
                root.dragging = "";
            }
            onCanceled: root.dragging = ""
        }
    }

    ModeFrame {
        id: ghost
        role: "control"
        active: true
        textColor: Theme.onAccent
        borderWidth: 0
        property string label
        visible: Drag.active
        height: 30
        radius: Theme.radius - 4
        color: Theme.accent
        z: 10
        Drag.active: root.dragging !== "" && (ghostMouseMoved.moved)
        Drag.keys: ["vesta-bar-item"]
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2

        // Only a real move counts as a drag; a plain click changes nothing.
        QtObject {
            id: ghostMouseMoved
            property bool moved: false
        }
        onXChanged: if (root.dragging !== "") ghostMouseMoved.moved = true
        onYChanged: if (root.dragging !== "") ghostMouseMoved.moved = true

        Connections {
            target: root
            function onDraggingChanged() {
                if (root.dragging === "")
                    ghostMouseMoved.moved = false;
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 10
            text: "⠿  " + ghost.label
            color: ghost.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: ghost.capitalization
            font.weight: ghost.strong ? Font.ExtraBold : Font.Normal
        }
    }
}
