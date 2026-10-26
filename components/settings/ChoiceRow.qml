import QtQuick
import qs.core

// Pick one of a few. Up to three options sit side by side; more open a list
// under the row. `model` is [{ id, name }]; the page writes the setting in
// onPicked.
Item {
    id: root

    property string label
    property var model: []
    property string current
    signal picked(string id)

    readonly property bool segmented: model.length <= 3
    readonly property string currentName: (model.find(o => o.id === current) ?? { name: current }).name
    property bool expanded: false

    // A long list (`searchable`) gets a filter field and scrolls by itself.
    property bool searchable: false
    property string filter
    readonly property var shownModel: {
        const f = filter.toLowerCase();
        return f === "" ? model : model.filter(o => o.name.toLowerCase().includes(f) || o.id.toLowerCase().includes(f));
    }
    onExpandedChanged: {
        filter = "";
        if (expanded && searchable)
            filterField.forceActiveFocus();
    }

    width: parent?.width ?? 0
    implicitHeight: expanded && !segmented ? list.y + list.height + 4 : 40

    Text {
        anchors.left: parent.left
        y: 20 - height / 2
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    // Few options: one button each, the chosen one filled.
    Row {
        visible: root.segmented
        anchors.right: parent.right
        y: 6
        spacing: 2

        Repeater {
            model: root.segmented ? root.model : []

            Rectangle {
                required property var modelData
                readonly property bool chosen: modelData.id === root.current
                width: segLabel.implicitWidth + 24
                height: 28
                radius: Theme.radius - 3
                color: chosen ? Theme.accent : segMouse.containsMouse ? Theme.overlay : Theme.surface

                Text {
                    id: segLabel
                    anchors.centerIn: parent
                    text: parent.modelData.name
                    color: parent.chosen ? Theme.onAccent : Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(parent.modelData.id)
                }
            }
        }
    }

    // Many options: a button showing the choice; clicking it opens the list.
    Rectangle {
        visible: !root.segmented
        anchors.right: parent.right
        y: 6
        width: Math.max(140, shown.implicitWidth + 40)
        height: 28
        radius: Theme.radius - 3
        color: dropMouse.containsMouse ? Theme.overlay : Theme.surface

        Text {
            id: shown
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentName
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.expanded ? "▴" : "▾"
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        MouseArea {
            id: dropMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Rectangle {
        id: filterBox
        visible: root.expanded && root.searchable
        anchors.right: parent.right
        y: 40
        width: 200
        height: visible ? 28 : 0
        radius: Theme.radius - 3
        color: Theme.surface
        border.width: 1
        border.color: filterField.activeFocus ? Theme.accent : "transparent"

        TextInput {
            id: filterField
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: 12
            text: root.filter
            onTextEdited: root.filter = text

            Text {
                visible: filterField.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: "Filter…"
                color: Theme.subtext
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

                Rectangle {
                    required property var modelData
                    readonly property bool chosen: modelData.id === root.current
                    width: list.width
                    height: 26
                    radius: Theme.radius - 4
                    color: chosen ? Theme.accent : itemMouse.containsMouse ? Theme.overlay : Theme.surface

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData.name
                        color: parent.chosen ? Theme.onAccent : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Pick before closing: closing empties the list and
                        // destroys this item mid-handler.
                        onClicked: {
                            root.picked(parent.modelData.id);
                            root.expanded = false;
                        }
                    }
                }
            }
        }
    }
}
