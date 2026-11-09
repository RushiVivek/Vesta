import QtQuick
import qs.core
import "../../services/lib/keynav.js" as K

// Pick one of a few. Up to three options sit side by side; more open a list
// under the row. `model` is [{ id, name }]; the page writes the setting in
// onPicked. From the keyboard: ← and → pick the next option side by side; a
// list opens on Space or Enter, ↑ and ↓ move through it, Enter picks, Esc
// closes it unchanged.
Item {
    id: root

    property string label
    property var model: []
    property string current
    signal picked(string id)

    // Up to three short choices sit side by side; longer ones (two sound
    // cards whose names differ only at the end) get a list instead, so
    // nothing is cut short.
    readonly property bool segmented: model.length <= 3 && segmentsWidth() <= choiceRoom

    // How wide the side-by-side buttons would be, in the mode's lettering.
    function segmentsWidth(): real {
        let w = 2 * (model.length - 1);
        for (const m of model) {
            const name = segStyle.capitalization === Font.AllUppercase ? m.name.toUpperCase() : m.name;
            w += segFont.advanceWidth(name) + 24;
        }
        return w;
    }
    // Never shown: asks the mode how a choice's text is set.
    ModeFrame {
        id: segStyle
        visible: false
        role: "control"
        color: Theme.surface
    }
    FontMetrics {
        id: segFont
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
        font.weight: segStyle.strong ? Font.ExtraBold : Font.Normal
    }
    readonly property string currentName: (model.find(o => o.id === current) ?? { name: current }).name
    property bool expanded: false

    // A long list (`searchable`) gets a filter field and scrolls by itself.
    property bool searchable: false
    property string filter
    readonly property var shownModel: {
        const f = filter.toLowerCase();
        return f === "" ? model : model.filter(o => o.name.toLowerCase().includes(f) || o.id.toLowerCase().includes(f));
    }
    // The list entry ↑ and ↓ have reached (an index in shownModel).
    property int highlight: -1
    onExpandedChanged: {
        filter = "";
        highlight = shownModel.findIndex(o => o.id === current);
        if (expanded && searchable)
            filterField.forceActiveFocus();
    }
    onFilterChanged: highlight = shownModel.length > 0 ? 0 : -1

    function move(dir) {
        highlight = K.step(shownModel.length, highlight, dir);
        // Keep it in sight in a list that scrolls.
        const top = highlight * 27;
        if (top < list.contentY)
            list.contentY = top;
        else if (top + 26 > list.contentY + list.height)
            list.contentY = top + 26 - list.height;
    }
    // Closing from the filter field hands the keyboard back to the row.
    function close() {
        expanded = false;
        if (filterField.activeFocus)
            forceActiveFocus();
    }
    function choose() {
        const o = shownModel[highlight];
        if (o)
            picked(o.id);
        close();
    }
    // Keys for an open list: from the row, or from its filter field.
    function listKey(event) {
        // Keys.onPressed lets every key through unless told: mark the ones
        // used here, or Esc would close the window too.
        event.accepted = true;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
            move(event.key === Qt.Key_Down ? 1 : -1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            choose();
        else if (event.key === Qt.Key_Escape)
            close();
        else
            event.accepted = false;
    }

    width: parent?.width ?? 0
    implicitHeight: expanded && !segmented ? list.y + list.height + 4 : 40
    activeFocusOnTab: true

    Keys.onPressed: event => {
        // Keys.onPressed lets every key through unless told: mark the ones
        // used here, or Esc would close the window too.
        event.accepted = true;
        if (segmented) {
            const dir = event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : 0;
            const id = dir === 0 ? "" : K.neighbour(model, current, dir);
            if (id !== "" && id !== current)
                picked(id);
            event.accepted = dir !== 0;
        } else if (expanded) {
            if (event.key === Qt.Key_Space)
                choose();
            else
                listKey(event);
        } else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            expanded = true;
        } else {
            event.accepted = false;
        }
    }

    Text {
        id: labelText
        anchors.left: parent.left
        y: 20 - height / 2
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    FocusRing {
        on: root.activeFocus
        anchors.fill: root.segmented ? segments : dropButton
        radius: Theme.radius
    }

    // Room the choices may take beside the label: long names (a sound
    // card's) are cut short instead of running over it.
    readonly property real choiceRoom: width - labelText.implicitWidth - 24

    // Few options: one button each, the chosen one filled.
    Row {
        id: segments
        visible: root.segmented
        anchors.right: parent.right
        y: 6
        spacing: 2

        Repeater {
            model: root.segmented ? root.model : []

            ModeFrame {
                role: "control"
                id: seg
                active: chosen
                textColor: chosen ? Theme.onAccent : Theme.text
                borderWidth: 0
                required property var modelData
                readonly property bool chosen: modelData.id === root.current
                width: Math.min(segLabel.implicitWidth + 24, (root.choiceRoom - 2 * (root.model.length - 1)) / Math.max(1, root.model.length))
                height: 28
                radius: Theme.radius - 3
                color: chosen ? Theme.accent : segMouse.containsMouse ? Theme.overlay : Theme.surface

                Text {
                    id: segLabel
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, seg.width - 16)
                    elide: Text.ElideRight
                    text: seg.modelData.name
                    color: seg.foreground
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(12)
                    font.capitalization: seg.capitalization
                    font.weight: seg.strong ? Font.ExtraBold : Font.Normal
                }
                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(seg.modelData.id)
                }
            }
        }
    }

    // Many options: a button showing the choice; clicking it opens the list.
    ModeFrame {
        id: dropButton
        role: "control"
        borderWidth: 0
        visible: !root.segmented
        anchors.right: parent.right
        y: 6
        width: Math.min(Math.max(140, shown.implicitWidth + 40), root.choiceRoom)
        height: 28
        radius: Theme.radius - 3
        color: dropMouse.containsMouse ? Theme.overlay : Theme.surface

        Text {
            id: shown
            anchors.left: parent.left
            anchors.leftMargin: 12
            width: Math.min(implicitWidth, dropButton.width - 40)
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentName
            color: dropButton.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: dropButton.capitalization
            font.weight: dropButton.strong ? Font.ExtraBold : Font.Normal
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.expanded ? "▴" : "▾"
            color: dropButton.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: dropButton.capitalization
            font.weight: dropButton.strong ? Font.ExtraBold : Font.Normal
        }
        MouseArea {
            id: dropMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // The row takes the keyboard too, so Esc closes the list
            // rather than the window.
            onClicked: {
                root.forceActiveFocus();
                root.expanded = !root.expanded;
            }
        }
    }

    ModeFrame {
        id: filterBox
        role: "control"
        visible: root.expanded && root.searchable
        anchors.right: parent.right
        y: 40
        width: 200
        height: visible ? 28 : 0
        radius: Theme.radius - 3
        color: Theme.surface
        borderWidth: 1
        borderColor: filterField.activeFocus ? Theme.accent : "transparent"

        TextInput {
            id: filterField
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: filterBox.foreground
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            text: root.filter
            onTextEdited: root.filter = text
            Keys.onPressed: event => root.listKey(event)

            Text {
                visible: filterField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: "Filter…"
                color: filterBox.muted
                font: filterField.font
            }
        }
    }

    Flickable {
        id: list
        visible: root.expanded && !root.segmented
        anchors.right: parent.right
        y: 40 + (filterBox.visible ? filterBox.height + 4 : 0)
        width: 200
        height: root.searchable ? Math.min(260, listColumn.implicitHeight) : listColumn.implicitHeight
        contentHeight: listColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: listColumn
            width: list.width
            spacing: 1

            Repeater {
                model: root.expanded && !root.segmented ? root.shownModel : []

                ModeFrame {
                    role: "control"
                    id: item
                    active: chosen
                    textColor: chosen ? Theme.onAccent : Theme.text
                    required property var modelData
                    required property int index
                    readonly property bool chosen: modelData.id === root.current
                    width: list.width
                    height: 26
                    radius: Theme.radius - 4
                    color: chosen ? Theme.accent : itemMouse.containsMouse || index === root.highlight ? Theme.overlay : Theme.surface
                    borderWidth: index === root.highlight ? 1 : 0
                    borderColor: Theme.accent

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.name
                        color: item.foreground
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(12)
                        font.capitalization: item.capitalization
                        font.weight: item.strong ? Font.ExtraBold : Font.Normal
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Pick before closing: closing empties the list and
                        // destroys this item mid-handler.
                        onClicked: {
                            root.picked(item.modelData.id);
                            root.expanded = false;
                        }
                    }
                }
            }
        }
    }
}
