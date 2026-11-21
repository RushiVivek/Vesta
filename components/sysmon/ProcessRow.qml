import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core
import "../../services/lib/sysmon.js" as M
import "../../services/lib/units.js" as U

// One row of the Apps page: an app or background group (chevron, icon, name,
// process count) or, indented under an open group, one of its processes
// (name and PID). Both show CPU and RAM, and the close / force kill buttons
// while hovered or selected.
ModeFrame {
    id: root
    role: "control"
    active: selected

    // A row from M.flatten: { type: "group", group } or { type: "proc", proc }.
    property var row: null
    // The group a process row sits under (for what a kill targets).
    property var group: null
    property bool selected: false
    property bool open: false
    // "Still running: …" / "Couldn't end it", or "".
    property string note: ""

    signal picked
    signal toggled
    signal menu(real x, real y)
    signal kill(bool force)

    readonly property bool isGroup: row?.type === "group"
    readonly property var item: isGroup ? row.group : (row?.proc ?? null)
    readonly property bool canClose: item ? M.killTargets(isGroup ? item : group, isGroup ? null : item, false).length > 0 : false
    readonly property bool canForce: item ? M.killTargets(isGroup ? item : group, isGroup ? null : item, true).length > 0 : false

    readonly property int valueWidth: 80
    readonly property int actionsWidth: 120

    function cpuText(v) {
        return v < 0 ? "–" : (v * 100).toFixed(1) + " %";
    }

    height: (isGroup ? 44 : 34) + (note !== "" ? 14 : 0)
    radius: Theme.radius
    color: isGroup ? Theme.surface : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.5)
    borderWidth: selected ? 2 : 0
    borderColor: Theme.accent

    // A handler, not the MouseArea's containsMouse: that turns false while
    // the pointer is over the row's own buttons, which hid them, which
    // turned it true again (a flicker loop).
    HoverHandler {
        id: hover
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            root.picked();
            if (event.button === Qt.RightButton)
                root.menu(event.x, event.y);
        }
        onDoubleClicked: if (root.isGroup)
            root.toggled()
    }

    Text {
        id: chevron
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        visible: root.isGroup
        text: root.open ? "▾" : "▸"
        color: root.muted
        font.pixelSize: 13

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.picked();
                root.toggled();
            }
        }
        font.capitalization: root.capitalization
        font.weight: root.strong ? Font.ExtraBold : Font.Normal
    }

    IconImage {
        id: icon
        x: 30
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 22
        visible: root.isGroup
        source: root.isGroup ? (root.item?.icon ?? "") : ""
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: root.isGroup ? 62 : 44
        anchors.right: values.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        Row {
            width: parent.width
            spacing: 8

            Text {
                id: name
                width: Math.min(implicitWidth, parent.width - sub.implicitWidth - 8)
                text: root.item?.name ?? ""
                elide: Text.ElideRight
                color: root.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(root.isGroup ? 14 : 13)
                font.capitalization: root.capitalization
                font.weight: root.strong ? Font.ExtraBold : Font.Normal
            }
            Text {
                id: sub
                anchors.baseline: name.baseline
                text: root.isGroup
                    ? (root.item && root.item.procs.length > 1 ? "· " + root.item.procs.length + " processes" : "")
                    : "PID " + (root.item?.pid ?? "")
                color: root.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
                font.capitalization: root.capitalization
                font.weight: root.strong ? Font.ExtraBold : Font.Normal
            }
        }
        Text {
            visible: root.note !== ""
            text: root.note
            color: Theme.urgent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.Normal
        }
    }

    Row {
        id: values
        anchors.right: parent.right
        anchors.rightMargin: root.actionsWidth
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: [root.cpuText(root.item?.cpu ?? -1), U.fileSize((root.item?.ramKb ?? root.item?.rssKb ?? 0) * 1024)]

            Text {
                required property string modelData
                width: root.valueWidth
                horizontalAlignment: Text.AlignRight
                text: modelData
                color: root.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }
        }
    }

    RowActions {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: hover.hovered || root.selected
        canClose: root.canClose
        canForce: root.canForce
        textColor: root.foreground
        mutedColor: root.muted
        onKill: force => {
            root.picked();
            root.kill(force);
        }
    }
}
